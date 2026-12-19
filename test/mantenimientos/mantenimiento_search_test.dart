import 'dart:async';
import 'package:app_lecturador/features/consumos/domain/entities/cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/direccion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/lecturas_resumen.dart';
import 'package:app_lecturador/features/home/presentation/providers/barrios_provider.dart';
import 'package:app_lecturador/features/mantenimientos/presentation/mantenimientos_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'buscador visible mientras carga; filtra al escribir y habilita registro al seleccionar',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final response = Completer<LecturasResumenEntity>();
    await tester.pumpWidget(ProviderScope(overrides: [
      resumenBarriosProvider.overrideWith((ref) => response.future),
    ], child: const MaterialApp(home: Scaffold(body: MantenimientosView()))));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Consultar'), findsNothing);
    response.complete(LecturasResumenEntity(
        month: '2026-12',
        total: 2,
        conLectura: 0,
        sinLectura: 0,
        direcciones: [],
        conexiones: [
          Conexion(
              id: 1,
              codigo: '000005',
              medidor: false,
              cliente: Cliente(nombres: 'ROSA', apellidos: 'QUISPE'),
              direccion: Direccion(nombre: 'Central')),
          Conexion(
              id: 2,
              codigo: '000006',
              medidor: false,
              cliente: Cliente(nombres: 'JUAN', apellidos: 'PEREZ'),
              direccion: Direccion(nombre: 'Central')),
        ]));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ROSA');
    await tester.pumpAndSettle();
    expect(find.text('000005 - ROSA QUISPE'), findsOneWidget);
    expect(find.text('000006 - JUAN PEREZ'), findsNothing);
    await tester.tap(find.text('000005 - ROSA QUISPE'));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Registrar mantenimiento');
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.enterText(find.byType(TextField), 'JUAN');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(find.text('000006 - JUAN PEREZ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
