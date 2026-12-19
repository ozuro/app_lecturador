import 'dart:convert';
import 'package:app_lecturador/features/consumos/data/datasources/registro_consumo_remote_datasource.dart';
import 'package:app_lecturador/features/consumos/data/datasources/edit_consumo_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'token': 'test-token'}));
  test(
      'envia valor manual, cambio de medidor y motivo; omite anterior en flujo normal',
      () async {
    final requests = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      requests.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response(
          jsonEncode({
            'data': {'id': 1}
          }),
          200);
    });
    final registro = RegistroConsumoRemoteDataSource(client: client);
    await registro.registrarConsumo(
        conexionId: 1,
        mes: '2026-12',
        consumoActual: 149,
        consumoAnterior: 134,
        habilitarLecturaAnterior: false);
    expect(requests.last.containsKey('consumo_anterior'), isFalse);
    await registro.registrarConsumo(
        conexionId: 1,
        mes: '2026-12',
        consumoActual: 149,
        consumoAnterior: 100,
        habilitarLecturaAnterior: true);
    expect(requests.last['consumo_anterior'], 100);
    final edit = EditConsumoRemoteDataSource(client: client);
    await edit.editConsumo(
        idConsumo: 1,
        conexionId: 1,
        mes: '2026-12',
        consumoActual: 8,
        consumoAnterior: 0,
        habilitarLecturaAnterior: false,
        medidorNuevo: true,
        motivoCambio: 'Medidor averiado');
    expect(requests.last['consumo_anterior'], 0);
    expect(requests.last['medidor_nuevo'], isTrue);
    expect(requests.last['motivo_cambio'], 'Medidor averiado');
  });
}
