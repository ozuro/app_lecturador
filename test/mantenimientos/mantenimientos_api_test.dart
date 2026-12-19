import 'dart:convert';

import 'package:app_lecturador/features/mantenimientos/data/mantenimientos_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'token': 'test-token'}));

  Map<String, dynamic> body() => {
        'conexion_id': 123,
        'clave_registro': MantenimientosApi.newUuid(),
        'descripcion': 'Reparación de tubería particular',
        'fecha': '2026-12-17',
        'monto': '15.50',
      };

  test('historial general no envia filtro de conexion', () async {
    final api = MantenimientosApi(client: MockClient((request) async {
      expect(request.url.queryParameters, {'por_pagina': '20', 'page': '2'});
      return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'data': [
                {'id': 5, 'conexion_id': 123},
                {'id': 6, 'conexion_id': 456}
              ],
              'current_page': 2,
              'last_page': 3,
              'total': 42,
            }
          }),
          200);
    }));
    final result = await api.list(null, 2);
    expect(result['data'], hasLength(2));
    expect(result['total'], 42);
    api.dispose();
  });
  test('UUID v4 válido y diferente por registro', () {
    final first = MantenimientosApi.newUuid();
    expect(
        first,
        matches(RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    expect(first, isNot(MantenimientosApi.newUuid()));
  });

  test(
      'persiste el contenido para reintentar tras reiniciar; 201 y 200 son éxito',
      () async {
    final requests = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer test-token');
      expect(request.headers['Accept'], 'application/json');
      expect(request.headers['Content-Type'], 'application/json');
      requests.add(request.body);
      return http.Response(
          jsonEncode({
            'success': true,
            'data': {'id': 5}
          }),
          requests.length == 1 ? 201 : 200);
    });
    final first = MantenimientosApi(client: client);
    final payload = body();
    await first.saveDraft(payload);
    expect((await first.register(payload))['id'], 5);
    final restarted = MantenimientosApi(client: client);
    final restored = await restarted.readDraft();
    expect(restored, payload);
    expect((await restarted.register(restored!))['id'], 5);
    expect(requests[0], requests[1]);
    await restarted.saveDraft(null);
    expect(await restarted.readDraft(), isNull);
  });

  test('lista conserva data.data y metadatos; detalle usa data', () async {
    final api = MantenimientosApi(client: MockClient((request) async {
      if (request.url.path.endsWith('/5')) {
        return http.Response(
            jsonEncode({
              'success': true,
              'data': {'id': 5}
            }),
            200);
      }
      expect(request.url.queryParameters,
          {'conexion_id': '123', 'por_pagina': '20', 'page': '2'});
      return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'data': [
                {'id': 5}
              ],
              'current_page': 2,
              'last_page': 3
            }
          }),
          200);
    }));
    final page = await api.list(123, 2);
    expect(page['data'], [
      {'id': 5}
    ]);
    expect(page['last_page'], 3);
    expect((await api.detail(5))['id'], 5);
  });

  test('409 no borra ni modifica el envío pendiente', () async {
    final api = MantenimientosApi(
        client: MockClient(
            (_) async => http.Response('{"message":"Conflicto"}', 409)));
    final payload = body();
    await api.saveDraft(payload);
    await expectLater(api.register(payload),
        throwsA(predicate((e) => e.toString().contains('UUID'))));
    expect(await api.readDraft(), payload);
  });

  test('el borrador no se comparte entre sesiones', () async {
    final api = MantenimientosApi();
    await api.saveDraft(body());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', 'another-user-token');
    expect(await api.readDraft(), isNull);
  });

  for (final status in [401, 403, 422]) {
    test('informa error $status', () async {
      final api = MantenimientosApi(
          client: MockClient((_) async => http.Response('{}', status)));
      await expectLater(api.list(123, 1), throwsException);
    });
  }
}
