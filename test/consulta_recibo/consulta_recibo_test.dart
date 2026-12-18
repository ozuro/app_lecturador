import 'dart:convert';

import 'package:app_lecturador/app/app.dart';
import 'package:app_lecturador/features/auth/presentation/pages/login_page.dart';
import 'package:app_lecturador/features/consulta_recibo/data/datasources/consulta_recibo_remote_datasource.dart';
import 'package:app_lecturador/features/consulta_recibo/presentation/pages/consulta_recibo_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> receipt() => {
      'numero_recibo': '000001',
      'mes_facturado': '2026-12',
      'fecha_vencimiento': '2027-01-05',
      'monto_mes': 206.5,
      'monto_pagado': 206.5,
      'saldo_pendiente': 0,
      'deuda_anterior': 0,
      'total_referencial': 0,
      'estado_texto': 'Pagado',
    };

void main() {
  test('consulta publica preserva ceros y no envia credenciales', () async {
    final source =
        ConsultaReciboRemoteDataSource(client: MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/consulta-conexion');
      expect(request.url.queryParameters['codigo'], '000001');
      expect(request.headers.containsKey('Authorization'), isFalse);
      return http.Response(
          jsonEncode({
            'data': {
              'cliente': {'nombre_completo': 'DANIELA QUISPE'},
              'codigo_conexion': '000001',
              'ultimo_recibo': receipt(),
              'historial': [receipt()],
            },
          }),
          200);
    }));
    addTearDown(source.dispose);
    final result = await source.consultar('000001');
    expect(result.codigo, '000001');
    expect(result.ultimo!.montoMes, 206.5);
    expect(result.ultimo!.saldo, 0);
    expect(result.historial.single.estado, 'Pagado');
  });

  test('codigo invalido no hace una peticion', () async {
    final source = ConsultaReciboRemoteDataSource(client: MockClient((_) async {
      fail('No debe consultar con un codigo incompleto');
    }));
    addTearDown(source.dispose);
    await expectLater(
        source.consultar('123'), throwsA(isA<ConsultaReciboException>()));
  });

  test('conserva el mensaje del servidor cuando no encuentra la conexion',
      () async {
    final source = ConsultaReciboRemoteDataSource(
        client: MockClient((_) async => http.Response(
            jsonEncode({'message': 'Conexión no encontrada', 'data': null}),
            404,
            headers: {'content-type': 'application/json; charset=utf-8'})));
    addTearDown(source.dispose);
    await expectLater(
        source.consultar('999999'),
        throwsA(isA<ConsultaReciboException>()
            .having((e) => e.message, 'message', 'Conexión no encontrada')));
  });

  testWidgets('abre consulta primero y administrador muestra login separado',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: App()));
    expect(find.text('Consulta tu recibo'), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    await tester.tap(find.text('Administrador'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Acceso administrador'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Consulta tu recibo'), findsOneWidget);
  });

  testWidgets('muestra recibo y limpia resultados al cambiar el codigo',
      (tester) async {
    final source = ConsultaReciboRemoteDataSource(
        client: MockClient((_) async => http.Response(
            jsonEncode({
              'data': {
                'cliente': {'nombre_completo': 'DANIELA QUISPE'},
                'codigo_conexion': '000001',
                'ultimo_recibo': receipt(),
                'historial': [receipt()],
              }
            }),
            200)));
    addTearDown(source.dispose);
    await tester
        .pumpWidget(MaterialApp(home: ConsultaReciboPage(dataSource: source)));
    await tester.enterText(find.byType(TextFormField), '000001');
    await tester.tap(find.text('Consultar recibo'));
    await tester.pumpAndSettle();
    expect(find.text('DANIELA QUISPE'), findsOneWidget);
    expect(find.text('Conexión 000001'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '000002');
    await tester.pump();
    expect(find.text('DANIELA QUISPE'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
