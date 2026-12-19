import 'dart:async';
import 'package:app_lecturador/features/consumos/data/repositories/consumo_repository_impl.dart';
import 'dart:convert';

import 'package:app_lecturador/features/consumos/data/datasources/consumo_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({'token': 'test-token'}));

  String validResponse() => jsonEncode({
        'filters': {'month': '2026-12'},
        'meta': {'total': 445, 'con_lectura': 356, 'sin_lectura': 89},
        'direcciones': [],
        'data': [],
      });

  test('comparte consultas simultaneas y permite actualizar despues', () async {
    final response = Completer<http.Response>();
    var calls = 0;
    final repository = ConsumosRepositoryImpl(
        ConsumosRemoteDataSource(client: MockClient((request) {
      calls++;
      return response.future;
    })));
    final first = repository.getConexiones(month: '2026-12');
    final second = repository.getConexiones(month: '2026-12');
    expect(identical(first, second), isTrue);
    response.complete(http.Response(validResponse(), 200));
    await Future.wait([first, second]);
    expect(calls, 1);
    await repository.getConexiones(month: '2026-12');
    expect(calls, 2);
  });

  test(
      'reintenta una lectura con JSON inválido conservando filtros y credenciales',
      () async {
    final requests = <http.Request>[];
    final source = ConsumosRemoteDataSource(client: MockClient((request) async {
      requests.add(request);
      return http.Response(
          requests.length == 1 ? '{incompleto' : validResponse(), 200);
    }));
    final summary =
        await source.getConexiones(month: '2026-12', direccionId: '8');
    expect(requests.length, 2);
    expect(requests.first.url, requests.last.url);
    expect(requests.last.url.queryParameters,
        {'month': '2026-12', 'direccion_id': '8'});
    expect(requests.last.headers['Authorization'], 'Bearer test-token');
    expect(summary.conLectura, 356);
    expect(summary.sinLectura, 0);
  });

  test('limita el reintento y no incluye el cuerpo privado en el error',
      () async {
    var calls = 0;
    final source = ConsumosRemoteDataSource(client: MockClient((_) async {
      calls++;
      return http.Response('{DATOS PRIVADOS', 200);
    }));
    await expectLater(
        source.getConexiones(month: '2026-12'),
        throwsA(isA<FormatException>()
            .having((e) => e.source, 'source', isNull)
            .having((e) => e.toString(), 'mensaje',
                isNot(contains('DATOS PRIVADOS')))));
    expect(calls, 2);
  });

  test('no repite una lectura exitosa ni un rechazo de permisos', () async {
    for (final status in [200, 403]) {
      var calls = 0;
      final source = ConsumosRemoteDataSource(client: MockClient((_) async {
        calls++;
        return http.Response(status == 200 ? validResponse() : '{}', status);
      }));
      if (status == 200) {
        await source.getConexiones(month: '2026-12');
      } else {
        await expectLater(
            source.getConexiones(month: '2026-12'), throwsException);
      }
      expect(calls, 1);
    }
  });
}
