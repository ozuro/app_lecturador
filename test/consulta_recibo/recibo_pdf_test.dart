import 'package:app_lecturador/core/config/api_config.dart';
import 'package:app_lecturador/features/consulta_recibo/domain/entities/consulta_recibo.dart';
import 'package:app_lecturador/features/consulta_recibo/presentation/widgets/consulta_resultado.dart';
import 'package:app_lecturador/features/consulta_recibo/presentation/widgets/recibo_pdf_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const pdfUrl =
    'http://servidor-anterior/consulta-conexion/descargar?codigo=000001';

void main() {
  test('lee la URL del PDF y mantiene el servidor local configurado', () {
    final result = ConsultaRecibo.fromJson({
      'codigo_conexion': '000001',
      'recibo_pdf_url': pdfUrl,
    });
    expect(result.reciboPdfUrl, pdfUrl);
    final uri = reciboPdfUri(result.reciboPdfUrl!, descargar: true);
    expect(uri.origin, Uri.parse(ApiConfig.baseUrl).origin);
    expect(uri.path, '/consulta-conexion/descargar');
    expect(uri.queryParameters, {'codigo': '000001', 'descargar': '1'});
    expect(
        reciboPdfUri('$pdfUrl&descargar=1', descargar: false).queryParameters,
        {'codigo': '000001'});
  });

  testWidgets('ver y descargar abren modos diferentes del mismo recibo',
      (tester) async {
    final opened = <Uri>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: ReciboPdfActions(
          url: pdfUrl,
          openUrl: (uri) async {
            opened.add(uri);
            return true;
          }),
    )));
    await tester.tap(find.text('Ver recibo'));
    await tester.pumpAndSettle();
    expect(opened.single.queryParameters.containsKey('descargar'), isFalse);
    await tester.tap(find.text('Descargar PDF'));
    await tester.pumpAndSettle();
    expect(opened.last.queryParameters['descargar'], '1');
    expect(opened.last.queryParameters['codigo'], '000001');
  });

  testWidgets('si no se puede abrir muestra error y permite reintentar',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: ReciboPdfActions(url: pdfUrl, openUrl: (_) async => false),
    )));
    await tester.tap(find.text('Ver recibo'));
    await tester.pumpAndSettle();
    expect(find.text('No se pudo abrir el recibo. Intenta nuevamente.'),
        findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNotNull);
  });

  testWidgets('conexion sin recibos no muestra acciones de PDF',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
      body: ConsultaResultado(
          consulta: ConsultaRecibo(
              titular: 'Titular', codigo: '000001', historial: [])),
    )));
    expect(find.byType(ReciboPdfActions), findsNothing);
  });
}
