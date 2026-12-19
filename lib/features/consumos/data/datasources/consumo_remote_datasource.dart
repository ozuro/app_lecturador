import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:app_lecturador/core/config/api_config.dart';
import 'package:app_lecturador/features/consumos/domain/entities/busqueda_cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/consumo.dart';
import 'package:app_lecturador/features/consumos/domain/entities/lecturas_resumen.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ConsumosRemoteDataSource {
  ConsumosRemoteDataSource({http.Client? client}) : _client = client;

  // Tests can simulate an incomplete response without accessing customer data.
  final http.Client? _client;
  final String baseUrl = '${ApiConfig.baseUrl}/api/consumos';

  Future<LecturasResumenEntity> getConexiones({
    required String month,
    String? direccionId,
  }) async {
    final token = await _token();

    final query = <String, String>{
      'month': month,
      if (direccionId != null && direccionId.isNotEmpty)
        'direccion_id': direccionId,
    };

    final uri = Uri.parse('$baseUrl/index').replace(queryParameters: query);

    for (var attempt = 0;; attempt++) {
      final elapsed = Stopwatch()..start();
      final response = await (_client?.get ?? http.get)(
        uri,
        headers: _headers(token),
      ).timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        debugPrint('Consumos GET: month=$month status=${response.statusCode} '
            'elapsed_ms=${elapsed.elapsedMilliseconds} bytes=${response.bodyBytes.length}');
      }

      if (response.statusCode != 200) {
        throw Exception(
            _extractError(response.body, 'Error al obtener lecturas'));
      }

      // Do not attach the response body to parsing errors: it contains customer data.
      final dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException catch (error) {
        if (kDebugMode) {
          debugPrint('Consumos response: month=$month attempt=${attempt + 1} '
              'status=${response.statusCode} bytes=${response.bodyBytes.length} '
              'offset=${error.offset}');
        }
        // A GET is safe to repeat if an intermittent response is malformed.
        if (attempt == 0) continue;
        throw const FormatException(
            'El servidor devolvió un JSON inválido al consultar conexiones.');
      }
      if (decoded is! Map<String, dynamic>) {
        if (kDebugMode) {
          debugPrint(
              'Consumos response: month=$month root=${decoded.runtimeType} '
              'bytes=${response.bodyBytes.length}');
        }
        throw const FormatException('La respuesta de conexiones no es válida.');
      }
      return LecturasResumenEntity.fromJson(decoded);
    }
  }

  Future<BusquedaClienteEntity> buscarPorDni(String dni) async {
    final token = await _token();
    final response = await (_client?.post ?? http.post)(
      Uri.parse('$baseUrl/buscar'),
      headers: _headers(token),
      body: jsonEncode({'dni': dni}),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception(
          _extractError(response.body, 'No se pudo buscar el cliente'));
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final data =
        decoded['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final clienteJson =
        data['cliente'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final conexionesJson =
        (clienteJson['conexion'] ?? clienteJson['conexiones']) as List? ??
            const [];

    final conexionesBase = conexionesJson
        .whereType<Map<String, dynamic>>()
        .map((json) => Conexion.fromJson({
              'conexion_id': json['id'],
              'codigo': json['codigo'],
              'tipo_servicio': json['tipo_servicio'],
              'estado': json['estado'],
              'medidor': json['medidor'],
              'observacion': json['observacion'],
              'ubicacion': json['ubicacion'],
              'cliente': clienteJson,
              'direccion': json['direccion'] ?? <String, dynamic>{},
              'consumos': const [],
              'tiene_lectura_registrada': false,
            }))
        .toList();

    final conexionesConLecturas = <Conexion>[];
    for (final conexion in conexionesBase) {
      final lecturas = await getLecturasPorConexion(conexion.id);
      conexionesConLecturas.add(
        Conexion(
          id: conexion.id,
          codigo: conexion.codigo,
          tipoServicio: conexion.tipoServicio,
          estado: conexion.estado,
          medidor: conexion.medidor,
          observacion: conexion.observacion,
          cliente: conexion.cliente,
          direccion: conexion.direccion,
          lectura: lecturas.isNotEmpty ? lecturas.first : null,
          consumos: lecturas,
          consumoAnteriorSugerido: conexion.consumoAnteriorSugerido,
          tieneLecturaRegistrada: lecturas.isNotEmpty,
        ),
      );
    }

    return BusquedaClienteEntity(
      cliente: Cliente.fromJson(clienteJson),
      conexiones: conexionesConLecturas,
    );
  }

  Future<List<Consumo>> getLecturasPorConexion(int conexionId) async {
    final token = await _token();
    final uri = Uri.parse('$baseUrl/lista').replace(
      queryParameters: {'conexion_id': '$conexionId'},
    );

    final response = await (_client?.get ?? http.get)(
      uri,
      headers: _headers(token),
    ).timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception(
          _extractError(response.body, 'No se pudo obtener el historial'));
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final data = decoded['data'] as List? ?? const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(Consumo.fromJson)
        .toList();
  }

  Future<String> _token() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      throw Exception('Usuario no autenticado. Token no encontrado.');
    }

    return token;
  }

  Map<String, String> _headers(String token) {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  String _extractError(String body, String fallback) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      return decoded['message']?.toString() ??
          decoded['mensaje']?.toString() ??
          fallback;
    } catch (_) {
      return fallback;
    }
  }
}
