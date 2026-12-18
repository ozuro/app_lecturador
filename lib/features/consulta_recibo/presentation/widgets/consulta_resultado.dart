import 'package:app_lecturador/features/consulta_recibo/domain/entities/consulta_recibo.dart';
import 'package:app_lecturador/features/consulta_recibo/presentation/widgets/recibo_pdf_actions.dart';
import 'package:flutter/material.dart';

String soles(double value) => 'S/ ${value.toStringAsFixed(2)}';

class ConsultaResultado extends StatelessWidget {
  const ConsultaResultado({super.key, required this.consulta});

  final ConsultaRecibo consulta;

  @override
  Widget build(BuildContext context) {
    final ultimo = consulta.ultimo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(consulta.titular,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text('Conexión ${consulta.codigo}'),
                if (ultimo == null) ...[
                  const SizedBox(height: 16),
                  const Text(
                      'Esta conexión todavía no tiene recibos registrados.'),
                ] else ...[
                  const SizedBox(height: 12),
                  _Estado(recibo: ultimo),
                  const Divider(height: 28),
                  LayoutBuilder(builder: (context, constraints) {
                    final width = constraints.maxWidth > 540
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _Dato(
                            width: width,
                            label: 'Saldo del último recibo',
                            value: soles(ultimo.saldo)),
                        _Dato(
                            width: width,
                            label: 'Deuda anterior',
                            value: soles(ultimo.deudaAnterior)),
                        _Dato(
                            width: width,
                            label: 'Total referencial',
                            value: soles(ultimo.total)),
                        _Dato(
                            width: width,
                            label: 'Vencimiento',
                            value:
                                ultimo.vencimiento ?? 'Sin fecha registrada'),
                      ],
                    );
                  }),
                  if (consulta.reciboPdfUrl?.isNotEmpty == true) ...[
                    const SizedBox(height: 20),
                    const Text('Último recibo',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    ReciboPdfActions(url: consulta.reciboPdfUrl!),
                  ],
                ],
              ],
            ),
          ),
        ),
        if (consulta.historial.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Historial de recibos',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...consulta.historial.map((recibo) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Recibo ${recibo.numero}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text('Periodo ${recibo.periodo}'),
                      const SizedBox(height: 10),
                      _Estado(recibo: recibo),
                      const Divider(height: 24),
                      _Importe(label: 'Monto del mes', value: recibo.montoMes),
                      _Importe(label: 'Pagado', value: recibo.pagado),
                      _Importe(label: 'Saldo pendiente', value: recibo.saldo),
                      _Importe(
                          label: 'Deuda anterior', value: recibo.deudaAnterior),
                      _Importe(label: 'Total referencial', value: recibo.total),
                    ],
                  ),
                ),
              )),
        ],
      ],
    );
  }
}

class _Estado extends StatelessWidget {
  const _Estado({required this.recibo});
  final ReciboPublico recibo;

  @override
  Widget build(BuildContext context) {
    final pagado = recibo.estado.toLowerCase() == 'pagado';
    final color = pagado ? const Color(0xFF168365) : const Color(0xFF9A6400);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
          color: color.withAlpha(20), borderRadius: BorderRadius.circular(20)),
      child: Text(recibo.estado,
          style: TextStyle(color: color, fontWeight: FontWeight.w700)),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.width, required this.label, required this.value});
  final double width;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFF2F7F8),
            borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 6),
          Text(value,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ]),
      );
}

class _Importe extends StatelessWidget {
  const _Importe({required this.label, required this.value});
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Text(soles(value),
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );
}
