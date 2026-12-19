import 'dart:convert';
import 'package:app_lecturador/core/config/api_config.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ObservacionConexionApi {
  Future<void> guardar(int conexionId, String observacion) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) throw Exception('Usuario no autenticado');
    final response = await http
        .put(
          Uri.parse(
              '${ApiConfig.baseUrl}/api/consumos/conexiones/$conexionId/observacion'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token'
          },
          body: jsonEncode({'observacion': observacion}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception(
          'No se pudo guardar la observacion. Revisa la conexion y tus permisos.');
    }
  }
}
