import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:flutter/material.dart';

class DatosConexionMantenimiento extends StatelessWidget {
  const DatosConexionMantenimiento({super.key, required this.conexion});
  final Conexion conexion;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Datos de la conexion'),
            const SizedBox(height: 8),
            Text(conexion.nombreCompleto,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Codigo: ${conexion.codigo ?? conexion.id}'),
            Text('ID de conexion: ${conexion.id}'),
            Text(
                '${conexion.cliente.documentoLabel}: ${conexion.cliente.documentoPrincipal}'),
            const SizedBox(height: 8),
            Text(conexion.direccion.descripcionCorta),
            Text(conexion.medidor ? 'Con medidor' : 'Sin medidor'),
          ]),
        ),
      );
}
