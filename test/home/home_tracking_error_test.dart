import 'package:app_lecturador/features/home/presentation/providers/home_tracking_provider.dart';
import 'package:app_lecturador/features/home/presentation/widgets/home_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('JSON inválido no expone datos del cliente y permite reintentar',
      (tester) async {
    var retries = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HomeTrackingSection(
      tracking: AsyncValue<HomeTrackingSummary>.error(
        const FormatException(
            'Unexpected character', 'DATOS PRIVADOS DEL CLIENTE', 3),
        StackTrace.current,
      ),
      onOpenPendingMonth: null,
      onRetry: () => retries++,
    ))));
    expect(find.textContaining('El servidor devolvió datos inválidos'),
        findsOneWidget);
    expect(find.textContaining('DATOS PRIVADOS'), findsNothing);
    expect(find.textContaining('FormatException'), findsNothing);
    await tester.tap(find.text('Reintentar seguimiento'));
    expect(retries, 1);
  });
}
