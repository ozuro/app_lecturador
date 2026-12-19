import 'package:app_lecturador/features/consumos/domain/entities/cliente.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/direccion.dart';
import 'package:app_lecturador/features/home/domain/entities/barrio_resumen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sin medidor no requiere lectura y no suma faltantes', () {
    final conexiones = List.generate(
        445,
        (i) => Conexion(
              id: i,
              medidor: i < 356,
              cliente: Cliente(),
              direccion: Direccion(nombre: 'Central'),
              tieneLecturaRegistrada: i < 356,
            ));
    final barrio = BarrioResumen.agrupar(conexiones).single;
    expect(barrio.total, 445);
    expect(barrio.registradas, 356);
    expect(barrio.sinMedidor, 89);
    expect(barrio.faltantes, 0);
    expect(conexiones.where((c) => c.lecturaPendiente), isEmpty);
  });
  test('agrupa calles del mismo barrio y cuenta lecturas sin duplicar barrios',
      () {
    Conexion conexion(int id, String? barrio, String nombre, bool registrada) =>
        Conexion(
          id: id,
          medidor: true,
          cliente: Cliente(),
          direccion: Direccion(id: id, nombre: nombre, barrio: barrio),
          tieneLecturaRegistrada: registrada,
        );
    final resumen = BarrioResumen.agrupar([
      conexion(1, ' CENTRAL ', 'Calle A', true),
      conexion(2, 'central', 'Calle B', false),
      conexion(3, null, 'Norte', false),
      conexion(4, null, '', true),
    ]);
    expect(resumen, hasLength(3));
    final central = resumen.firstWhere((b) => b.clave == 'central');
    expect(central.total, 2);
    expect(central.registradas, 1);
    expect(central.faltantes, 1);
    expect(resumen.fold<int>(0, (sum, b) => sum + b.total), 4);
  });
}
