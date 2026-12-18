import 'dart:async';
import 'dart:convert';

import 'package:app_lecturador/core/config/api_config.dart';
import 'package:app_lecturador/features/consulta_recibo/domain/entities/consulta_recibo.dart';
import 'package:http/http.dart' as http;

class ConsultaReciboException implements Exception {
  const ConsultaReciboException(this.message);
  final String message;
}

class ConsultaReciboRemoteDataSource {
  ConsultaReciboRemoteDataSource({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<ConsultaRecibo> consultar(String codigo) async {
    if (!RegExp(r'^\d{6}$').hasMatch(codigo)) {
      throw const ConsultaReciboException(
          'Ingresa los 6 dígitos de tu conexión.');
    }
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/consulta-conexion')
          .replace(queryParameters: {'codigo': codigo});
      final response = await _client.get(uri, headers: {
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 20));
      if (response.statusCode >= 500) {
        throw const ConsultaReciboException(
            'El servicio no está disponible. Intenta nuevamente.');
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200 || json['data'] == null) {
        throw ConsultaReciboException(
            json['message']?.toString() ?? 'No se pudo consultar la conexión.');
      }
      return ConsultaRecibo.fromJson(json['data'] as Map<String, dynamic>);
    } on TimeoutException {
      throw const ConsultaReciboException(
          'La conexión tardó demasiado. Intenta nuevamente.');
    } on http.ClientException {
      throw const ConsultaReciboException(
          'No se pudo conectar. Revisa tu conexión e intenta nuevamente.');
    } on FormatException {
      throw const ConsultaReciboException(
          'El servicio devolvió una respuesta inválida. Intenta nuevamente.');
    }
  }

  void dispose() => _client.close();
}
