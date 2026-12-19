import 'package:app_lecturador/features/consumos/domain/entities/busqueda_cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/consumo.dart';
import 'package:app_lecturador/features/consumos/domain/entities/direccion.dart';
import 'package:app_lecturador/features/consumos/domain/repositories/consumo_repository.dart';
import 'package:app_lecturador/features/consumos/presentation/pages/buscar_consumo_page.dart';
import 'package:app_lecturador/features/consumos/presentation/pages/consulta_conexion_page.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_notifier.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repository extends Fake implements ConsumosRepository {
  _Repository(this.result);
  final BusquedaClienteEntity result;
  @override
  Future<BusquedaClienteEntity> buscarPorDni(String dni) async => result;
}

void main() {
  for (final count in [1, 2]) {
    testWidgets(
        'busqueda con $count conexiones abre consulta y elige si corresponde',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final cliente =
          Cliente(nombres: 'JUANA', apellidos: 'PEREZ', dni: '12345678');
      final conexiones = List.generate(
          count,
          (index) => Conexion(
                  id: index + 1,
                  codigo: '00000${index + 1}',
                  medidor: true,
                  cliente: cliente,
                  direccion: Direccion(nombre: 'Barrio $index'),
                  consumos: [
                    Consumo(
                        mes: '2026-12',
                        consumoAnterior: 100,
                        consumoActual: 122),
                  ]));
      final notifier = ConsumoNotifier(_Repository(
          BusquedaClienteEntity(cliente: cliente, conexiones: conexiones)));
      await tester.pumpWidget(ProviderScope(
          overrides: [consumoNotifierProvider.overrideWith((ref) => notifier)],
          child:
              const MaterialApp(home: Scaffold(body: BuscarConsumoScreen()))));
      await tester.enterText(find.byType(TextField), '12345678');
      await tester.tap(find.text('Buscar cliente'));
      await tester.pumpAndSettle();
      if (count == 2) {
        expect(find.text('Selecciona una conexion'), findsOneWidget);
        expect(find.byType(ConsultaConexionPage), findsNothing);
        await tester.tap(find.text('Conexion 000002'));
        await tester.pumpAndSettle();
      }
      expect(find.byType(ConsultaConexionPage), findsOneWidget);
      expect(find.text('Conexion 00000$count'), findsOneWidget);
      expect(find.text('Solo consulta'), findsOneWidget);
      expect(
          find.textContaining('Consumo total registrado: 22'), findsOneWidget);
      expect(find.text('Periodo 2026-12'), findsOneWidget);
      expect(find.text('Registrar lectura'), findsNothing);
      expect(find.text('Registrar mantenimiento'), findsNothing);
      expect(find.text('Editar'), findsNothing);
      expect(find.text('Mantenimientos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
