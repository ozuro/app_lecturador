import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/mantenimientos/data/mantenimientos_api.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'widgets/datos_conexion_mantenimiento.dart';

String estadoMantenimiento(dynamic value) => switch (value) {
      'pendiente_facturacion' => 'Pendiente de facturación',
      'facturado' => 'Facturado',
      'anulado' => 'Anulado',
      null || '' => 'Sin estado',
      _ => value.toString().replaceAll('_', ' '),
    };

String fechaMantenimiento(dynamic value) {
  final date = DateTime.tryParse('${value ?? ''}');
  return date == null ? 'Sin fecha' : DateFormat('dd/MM/yyyy').format(date);
}

String montoMantenimiento(dynamic value) {
  final amount = num.tryParse('${value ?? ''}');
  return amount == null
      ? 'Sin monto'
      : 'S/ ${NumberFormat('#,##0.00', 'en_US').format(amount)}';
}

class DetalleMantenimientoPage extends StatefulWidget {
  const DetalleMantenimientoPage(
      {super.key, required this.api, required this.id, this.conexion});
  final MantenimientosApi api;
  final int id;
  final Conexion? conexion;

  @override
  State<DetalleMantenimientoPage> createState() =>
      _DetalleMantenimientoPageState();
}

class _DetalleMantenimientoPageState extends State<DetalleMantenimientoPage> {
  late Future<Map<String, dynamic>> _future;
  @override
  void initState() {
    super.initState();
    _future = widget.api.detail(widget.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF4F8FB),
        appBar: AppBar(title: const Text('Detalle del mantenimiento')),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off_outlined, size: 40),
                          const SizedBox(height: 12),
                          const Text('No se pudo cargar el mantenimiento.',
                              textAlign: TextAlign.center),
                          TextButton.icon(
                              onPressed: () => setState(
                                  () => _future = widget.api.detail(widget.id)),
                              icon: const Icon(Icons.refresh),
                              label: const Text('Reintentar')),
                        ],
                      )));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            final color = switch (data['estado']) {
              'facturado' => const Color(0xFF18794E),
              'anulado' => const Color(0xFF667085),
              _ => const Color(0xFF9A6700),
            };
            final conexion = widget.conexion;
            return ListView(padding: const EdgeInsets.all(20), children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                    color: const Color(0xFF005B70),
                    borderRadius: BorderRadius.circular(24)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.build_outlined,
                            color: Colors.white, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(
                                'Mantenimiento #${data['id'] ?? widget.id}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700))),
                      ]),
                      const SizedBox(height: 20),
                      const Text('Monto del mantenimiento',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 4),
                      Text(montoMantenimiento(data['monto']),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 18),
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12)),
                          child: Text(estadoMantenimiento(data['estado']),
                              style: TextStyle(
                                  color: color, fontWeight: FontWeight.w700))),
                    ]),
              ),
              const SizedBox(height: 16),
              _Section(
                  title: 'Descripción',
                  icon: Icons.notes_rounded,
                  child: Text('${data['descripcion'] ?? 'Sin descripción'}',
                      style: const TextStyle(fontSize: 16, height: 1.5))),
              const SizedBox(height: 16),
              _Section(
                  title: 'Datos del registro',
                  icon: Icons.event_note_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DetailRow(
                          label: 'Fecha',
                          value: fechaMantenimiento(data['fecha'])),
                      _DetailRow(
                          label: 'Conexión',
                          value:
                              '${conexion?.id == data['conexion_id'] ? conexion?.codigo ?? data['conexion_id'] : data['conexion_id'] ?? 'Sin conexión'}'),
                      if (data['recibo_id'] != null)
                        _DetailRow(
                            label: 'Recibo vinculado',
                            value: '#${data['recibo_id']}'),
                    ],
                  )),
              if (conexion != null && conexion.id == data['conexion_id']) ...[
                const SizedBox(height: 16),
                DatosConexionMantenimiento(conexion: conexion),
              ],
            ]);
          },
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(
      {required this.title, required this.icon, required this.child});
  final String title;
  final IconData icon;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(icon, size: 20, color: const Color(0xFF005B70)),
            const SizedBox(width: 8),
            Expanded(
                child:
                    Text(title, style: Theme.of(context).textTheme.titleMedium))
          ]),
          const SizedBox(height: 14),
          child,
        ]),
      ));
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(color: Color(0xFF667085)))),
          const SizedBox(width: 12),
          Expanded(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ));
}
