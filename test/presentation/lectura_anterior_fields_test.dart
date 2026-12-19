import 'package:app_lecturador/features/consumos/domain/entities/cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/direccion.dart';
import 'package:app_lecturador/features/consumos/presentation/widgets/lectura_anterior_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final initial in [true, false]) {
    testWidgets(
        'modal valida lectura y motivo; cancelar conserva valores: $initial',
        (tester) async {
      final fields = GlobalKey<LecturaAnteriorFieldsState>();
      final conexion = Conexion(
          id: 1,
          medidor: true,
          cliente: Cliente(),
          direccion: Direccion(nombre: 'Central'),
          permiteLecturaInicial: initial,
          consumoAnteriorSugerido: 134);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: LecturaAnteriorFields(
                  key: fields, conexion: conexion, editing: false))));
      expect(find.text('Cambio de medidor'), findsNothing);
      await tester.tap(find.byTooltip('Opciones de lectura'));
      await tester.pumpAndSettle();
      final input = find.byType(TextFormField).first;
      expect(
          tester
              .widget<EditableText>(find.descendant(
                  of: input, matching: find.byType(EditableText)))
              .readOnly,
          isTrue);
      expect(find.text('Ingresar lectura inicial manual'),
          initial ? findsOneWidget : findsNothing);
      if (initial) {
        await tester.tap(find.text('Ingresar lectura inicial manual'));
        await tester.pumpAndSettle();
        await tester.enterText(input, '100');
      }
      await tester.tap(find.text('Cambio de medidor'));
      await tester.pumpAndSettle();
      await tester.enterText(input, '0');
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).last,
          'Se reemplazo por falla del contador');
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(fields.currentState!.medidorNuevo, isTrue);
      expect(fields.currentState!.lecturaAnterior, 0);
      expect(
          fields.currentState!.motivo, 'Se reemplazo por falla del contador');
      await tester.tap(find.byTooltip('Opciones de lectura'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '25');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(fields.currentState!.lecturaAnterior, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
