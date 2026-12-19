import 'package:app_lecturador/features/consumos/domain/entities/busqueda_cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/consumo.dart';
import 'package:app_lecturador/features/consumos/domain/entities/direccion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/lecturas_resumen.dart';
import 'package:app_lecturador/features/consumos/domain/repositories/consumo_repository.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ConsumoNotifier', () {
    test('conserva datos si falla refresco y limpia al consultar otro periodo',
        () async {
      final conexion = Conexion(
          id: 1,
          medidor: true,
          cliente: Cliente(nombres: 'Ana'),
          direccion: Direccion(nombre: 'Central'));
      final repository = _FakeConsumosRepository(
          resumen: LecturasResumenEntity(
        month: '2026-12',
        total: 1,
        conLectura: 0,
        sinLectura: 1,
        direcciones: [],
        conexiones: [conexion],
      ));
      final notifier = ConsumoNotifier(repository);
      await notifier.loadConsumos(year: '2026', month: '12');
      repository.loadError = Exception('fallo temporal');
      await notifier.loadConsumos(year: '2026', month: '12');
      expect(notifier.state.hasLoaded, isTrue);
      expect(notifier.state.data.single.id, 1);
      expect(notifier.state.error, contains('fallo temporal'));
      await notifier.loadConsumos(year: '2026', month: '11');
      expect(notifier.state.hasLoaded, isFalse);
      expect(notifier.state.data, isEmpty);
      expect(notifier.state.totalConexiones, 0);
    });

    test('abre resumen cargado y limpia el error sin repetir la consulta',
        () async {
      final notifier = ConsumoNotifier(
          _FakeConsumosRepository(loadError: Exception('JSON invalido')));
      await notifier.loadConsumos(year: '2026', month: '12', direccionId: '1');
      expect(notifier.state.error, isNotNull);
      notifier.applyResumen(const LecturasResumenEntity(
        month: '2026-12',
        total: 445,
        conLectura: 356,
        sinLectura: 0,
        direcciones: [],
        conexiones: [],
      ));
      expect(notifier.state.error, isNull);
      expect(notifier.state.isLoading, isFalse);
      expect(notifier.state.direccionId, isNull);
      expect(notifier.state.totalConexiones, 445);
      expect(notifier.state.lecturasFaltantes, 0);
    });
    test('limpia la direccion al volver a todos los barrios', () async {
      final notifier = ConsumoNotifier(_FakeConsumosRepository());
      await notifier.loadConsumos(year: '2026', month: '03', direccionId: '1');
      expect(notifier.state.direccionId, '1');
      await notifier.loadConsumos(year: '2026', month: '03');
      expect(notifier.state.direccionId, isNull);
    });

    test('carga consumos y actualiza el estado correctamente', () async {
      final repository = _FakeConsumosRepository(
        resumen: LecturasResumenEntity(
          month: '2026-03',
          total: 1,
          conLectura: 1,
          sinLectura: 0,
          direcciones: [
            Direccion(id: 1, nombre: 'Jajanra', distrito: 'Capachica'),
          ],
          conexiones: [
            Conexion(
              id: 1,
              codigo: '0001',
              medidor: true,
              cliente: Cliente(
                id: 1,
                tipoPersona: 'natural',
                nombres: 'Juan',
                apellidos: 'Perez',
                dni: '12345678',
              ),
              direccion: Direccion(
                id: 1,
                nombre: 'Jajanra',
                distrito: 'Capachica',
              ),
              tieneLecturaRegistrada: true,
            ),
          ],
        ),
      );

      final notifier = ConsumoNotifier(repository);

      await notifier.loadConsumos(year: '2026', month: '03');

      expect(notifier.state.isLoading, isFalse);
      expect(notifier.state.month, '2026-03');
      expect(notifier.state.totalConexiones, 1);
      expect(notifier.state.lecturasRegistradas, 1);
      expect(notifier.state.lecturasFaltantes, 0);
      expect(notifier.state.data, hasLength(1));
      expect(notifier.state.error, isNull);
    });

    test('guarda error en el estado si falla la carga de consumos', () async {
      final repository = _FakeConsumosRepository(
        loadError: Exception('fallo al cargar'),
      );

      final notifier = ConsumoNotifier(repository);

      await notifier.loadConsumos(year: '2026', month: '03');

      expect(notifier.state.isLoading, isFalse);
      expect(notifier.state.error, contains('fallo al cargar'));
    });

    test('buscarPorDni actualiza searchResult cuando la busqueda es exitosa',
        () async {
      final cliente = Cliente(
        id: 99,
        tipoPersona: 'juridica',
        razonSocial: 'COMISARIA PNP',
        ruc: '10406805714',
      );

      final repository = _FakeConsumosRepository(
        searchResult: BusquedaClienteEntity(
          cliente: cliente,
          conexiones: const [],
        ),
      );

      final notifier = ConsumoNotifier(repository);

      await notifier.buscarPorDni('10406805714');

      expect(notifier.state.isSearching, isFalse);
      expect(
          notifier.state.searchResult?.cliente.nombreCompleto, 'COMISARIA PNP');
      expect(notifier.state.searchError, isNull);
    });
  });
}

class _FakeConsumosRepository implements ConsumosRepository {
  _FakeConsumosRepository({
    this.resumen,
    this.searchResult,
    this.loadError,
    this.searchError,
  });

  final LecturasResumenEntity? resumen;
  final BusquedaClienteEntity? searchResult;
  Exception? loadError;
  final Exception? searchError;

  @override
  Future<LecturasResumenEntity> getConexiones({
    required String month,
    String? direccionId,
  }) async {
    if (loadError != null) throw loadError!;
    return resumen!;
  }

  @override
  Future<BusquedaClienteEntity> buscarPorDni(String dni) async {
    if (searchError != null) throw searchError!;
    return searchResult!;
  }

  @override
  Future<List<Consumo>> getLecturasPorConexion(int conexionId) async {
    return const <Consumo>[];
  }
}
