import 'dart:convert';
import 'dart:math';

import 'package:app_lecturador/core/config/api_config.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MantenimientosApi {
  MantenimientosApi({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static String newUuid() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<Map<String, dynamic>> _request(String path,
      {Map<String, dynamic>? body}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null || token.isEmpty) {
      throw Exception('Sesión vencida. Inicia sesión nuevamente.');
    }
    final headers = {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final uri = Uri.parse('${ApiConfig.mantenimientosUrl}/mantenimientos$path');
    final response = await (body == null
            ? _client.get(uri, headers: headers)
            : _client.post(uri, headers: headers, body: jsonEncode(body)))
        .timeout(const Duration(seconds: 30));
    Map<String, dynamic> decoded = {};
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw Exception(
          'Respuesta inválida del servidor (${response.statusCode}).');
    }
    if ((response.statusCode != 200 && response.statusCode != 201) ||
        decoded['success'] == false) {
      final fallback = switch (response.statusCode) {
        401 => 'Sesión vencida. Inicia sesión nuevamente.',
        403 =>
          'Se requiere el permiso de Consumo y pertenecer a la directiva activa.',
        409 =>
          'El UUID ya fue utilizado con otros datos. Revisa el historial antes de crear otro registro.',
        422 =>
          'Revisa los datos y verifica que el cliente y la conexión estén activos.',
        _ => 'No se pudo completar la solicitud (${response.statusCode}).',
      };
      final errors = decoded['errors'];
      throw Exception(response.statusCode == 409
          ? fallback
          : '${decoded['message'] ?? fallback}${errors is Map ? '\n${errors.values.expand((v) => v is List ? v : [
              v
            ]).join('\n')}' : ''}');
    }
    return decoded;
  }

  Future<Map<String, dynamic>> list(int? conexionId, int page) async => Map<
      String, dynamic>.from((await _request(
          '?${conexionId == null ? '' : 'conexion_id=$conexionId&'}por_pagina=20&page=$page'))[
      'data'] as Map);

  Future<Map<String, dynamic>> detail(int id) async =>
      Map<String, dynamic>.from((await _request('/$id'))['data'] as Map);

  Future<Map<String, dynamic>> register(Map<String, dynamic> body) async =>
      Map<String, dynamic>.from(
          (await _request('', body: body))['data'] as Map);

  // Scope drafts to the authenticated session without storing another token.
  Future<String> _draftKey(SharedPreferences prefs) async {
    final token = prefs.getString('token') ?? '';
    // Two independent fingerprints avoid using a bearer credential as a key.
    var a = 2166136261;
    var b = 5381;
    for (final byte in utf8.encode(token)) {
      a = ((a ^ byte) * 16777619) & 0xffffffff;
      b = ((b * 33) ^ byte) & 0xffffffff;
    }
    return 'mantenimiento_pendiente_${a}_$b';
  }

  Future<Map<String, dynamic>?> readDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(await _draftKey(prefs));
    return raw == null
        ? null
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> saveDraft(Map<String, dynamic>? body) async {
    final prefs = await SharedPreferences.getInstance();
    final key = await _draftKey(prefs);
    final saved = body == null
        ? await prefs.remove(key)
        : await prefs.setString(key, jsonEncode(body));
    if (!saved) throw Exception('No se pudo guardar el envío pendiente.');
  }

  void dispose() => _client.close();
}
