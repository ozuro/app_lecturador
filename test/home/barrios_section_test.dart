import 'package:app_lecturador/features/home/domain/entities/barrio_resumen.dart';
import 'package:app_lecturador/features/home/presentation/providers/barrios_provider.dart';
import 'package:app_lecturador/features/home/presentation/widgets/barrios_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra completado para barrio sin pendientes y conserva acceso',
      (tester) async {
    String? opened;
    await tester.pumpWidget(ProviderScope(
        overrides: [
          barriosProvider.overrideWith((ref) async => const [
                BarrioResumen(
                    clave: 'capano',
                    nombre: 'CAPANO',
                    total: 21,
                    registradas: 16,
                    sinMedidor: 5,
                    faltantes: 0),
                BarrioResumen(
                    clave: 'central',
                    nombre: 'CENTRAL',
                    total: 4,
                    registradas: 2,
                    sinMedidor: 1,
                    faltantes: 1),
              ]),
        ],
        child: MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
          child: BarriosSection(onOpenBarrio: (barrio) => opened = barrio),
        )))));
    await tester.pumpAndSettle();
    expect(find.text('Completado'), findsOneWidget);
    expect(find.text('0 faltantes'), findsNothing);
    expect(find.text('1 faltantes'), findsOneWidget);
    await tester.tap(find.text('CAPANO'));
    expect(opened, 'capano');
  });
}
