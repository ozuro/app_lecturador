import 'package:app_lecturador/features/consumos/domain/entities/cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/direccion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/lecturas_resumen.dart';
import 'package:app_lecturador/features/consumos/domain/repositories/consumo_repository.dart';
import 'package:app_lecturador/features/consumos/presentation/pages/consumos_page.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_notifier.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repository extends Fake implements ConsumosRepository {}

void main() {
  for (final scenario in [(true, true), (true, false), (false, false)]) {
    testWidgets('abre mantenimiento con datos de conexion: $scenario',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());
      final conexion = Conexion(
          id: 1992,
          codigo: '000021',
          medidor: scenario.$1,
          tieneLecturaRegistrada: scenario.$2,
          cliente:
              Cliente(nombres: 'JUANA', apellidos: 'PEREZ', dni: '12345678'),
          direccion: Direccion(nombre: 'CENTRAL', calle: 'JR JULIACA'));
      final notifier = ConsumoNotifier(_Repository())
        ..applyResumen(LecturasResumenEntity(
            month: '2026-12',
            total: 1,
            conLectura: scenario.$2 ? 1 : 0,
            sinLectura: conexion.lecturaPendiente ? 1 : 0,
            direcciones: [],
            conexiones: [conexion]));
      await tester.pumpWidget(ProviderScope(overrides: [
        consumoNotifierProvider.overrideWith((ref) => notifier),
      ], child: const MaterialApp(home: Scaffold(body: ConsumosView()))));
      await tester.pumpAndSettle();
      final button = find.byTooltip('Registrar mantenimiento');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Registrar mantenimiento'), findsOneWidget);
      expect(find.text('JUANA PEREZ'), findsOneWidget);
      expect(find.text('Codigo: 000021'), findsOneWidget);
      expect(find.text('ID de conexion: 1992'), findsOneWidget);
      expect(find.text('DNI: 12345678'), findsOneWidget);
      expect(find.textContaining('JR JULIACA'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
