import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';

class BarrioResumen {
  const BarrioResumen(
      {required this.clave,
      required this.nombre,
      required this.total,
      required this.registradas,
      this.sinMedidor = 0,
      required this.faltantes});

  final String clave;
  final String nombre;
  final int total;
  final int registradas;
  final int faltantes;
  final int sinMedidor;
  int get lecturasRequeridas => registradas + faltantes;

  static List<BarrioResumen> agrupar(Iterable<Conexion> conexiones) {
    final grupos = <String, List<Conexion>>{};
    for (final conexion in conexiones) {
      grupos
          .putIfAbsent(conexion.direccion.claveBarrio, () => [])
          .add(conexion);
    }
    return grupos.entries
        .map((grupo) => BarrioResumen(
              clave: grupo.key,
              nombre: grupo.value.first.direccion.nombreBarrio,
              total: grupo.value.length,
              faltantes: grupo.value.where((c) => c.lecturaPendiente).length,
              sinMedidor: grupo.value.where((c) => !c.medidor).length,
              registradas:
                  grupo.value.where((c) => c.tieneLecturaRegistrada).length,
            ))
        .toList()
      ..sort((a, b) => a.clave.compareTo(b.clave));
  }
}
