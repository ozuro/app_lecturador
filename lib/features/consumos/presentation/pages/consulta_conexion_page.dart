import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/domain/entities/consumo.dart';
import 'package:app_lecturador/features/mantenimientos/data/mantenimientos_api.dart';
import 'package:app_lecturador/features/mantenimientos/presentation/historial_mantenimientos_page.dart';
import 'package:flutter/material.dart';

class ConsultaConexionPage extends StatefulWidget {
  const ConsultaConexionPage({super.key, required this.conexion});
  final Conexion conexion;
  @override
  State<ConsultaConexionPage> createState() => _ConsultaConexionPageState();
}

class _ConsultaConexionPageState extends State<ConsultaConexionPage> {
  final _api = MantenimientosApi();
  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conexion = widget.conexion;
    final lecturas = List<Consumo>.of(conexion.consumos)
      ..sort((a, b) => (b.mes ?? '').compareTo(a.mes ?? ''));
    final total = lecturas.fold<int>(
        0,
        (sum, c) =>
            sum +
            ((c.consumoActual ?? 0) - (c.consumoAnterior ?? 0))
                .clamp(0, 2147483647));
    return DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar:
              AppBar(title: Text('Conexion ${conexion.codigo ?? conexion.id}')),
          body: Column(children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Card(
                    child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(conexion.nombreCompleto,
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 6),
                        Text(
                            '${conexion.cliente.documentoLabel}: ${conexion.cliente.documentoPrincipal}'),
                        Text(conexion.direccion.descripcionCorta),
                        const SizedBox(height: 10),
                        const Row(children: [
                          Icon(Icons.visibility_outlined, size: 16),
                          SizedBox(width: 6),
                          Text('Solo consulta')
                        ]),
                      ]),
                ))),
            const TabBar(tabs: [
              Tab(text: 'Consumos', icon: Icon(Icons.water_drop_outlined)),
              Tab(text: 'Mantenimientos', icon: Icon(Icons.build_outlined))
            ]),
            Expanded(
                child: TabBarView(children: [
              ListView(padding: const EdgeInsets.all(16), children: [
                Text('Consumo total registrado: $total m³',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                if (lecturas.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                          'No hay consumos registrados para esta conexion.')),
                ...lecturas.map((c) => Card(
                        child: ExpansionTile(
                      title: Text('Periodo ${c.mes ?? '-'}'),
                      subtitle: Text(
                          'Inicial: ${c.consumoAnterior ?? 0}  ·  Final: ${c.consumoActual ?? 0}'),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                            'Consumo: ${((c.consumoActual ?? 0) - (c.consumoAnterior ?? 0)).clamp(0, 2147483647)} m³'),
                        Text(c.estadoReciboLabel),
                        if (c.motivoCambio?.isNotEmpty == true)
                          Text('Observacion: ${c.motivoCambio}'),
                      ],
                    ))),
              ]),
              HistorialMantenimientosPage(
                  api: _api,
                  conexionId: conexion.id,
                  conexiones: [conexion],
                  embedded: true),
            ])),
          ]),
        ));
  }
}
