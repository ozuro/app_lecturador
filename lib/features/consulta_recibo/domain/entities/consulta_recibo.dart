class ReciboPublico {
  const ReciboPublico({
    required this.numero,
    required this.periodo,
    required this.estado,
    required this.montoMes,
    required this.pagado,
    required this.saldo,
    required this.deudaAnterior,
    required this.total,
    this.vencimiento,
  });

  final String numero;
  final String periodo;
  final String estado;
  final double montoMes;
  final double pagado;
  final double saldo;
  final double deudaAnterior;
  final double total;
  final String? vencimiento;

  factory ReciboPublico.fromJson(Map<String, dynamic> json) {
    double amount(String key) =>
        double.tryParse(json[key]?.toString() ?? '') ?? 0;
    return ReciboPublico(
      numero: json['numero_recibo']?.toString() ?? '',
      periodo: json['mes_facturado']?.toString() ?? '',
      estado: json['estado_texto']?.toString() ??
          json['estado_cobranza']?.toString() ??
          '',
      montoMes: amount('monto_mes'),
      pagado: amount('monto_pagado'),
      saldo: amount('saldo_pendiente'),
      deudaAnterior: amount('deuda_anterior'),
      total: amount('total_referencial'),
      vencimiento: json['fecha_vencimiento']?.toString(),
    );
  }
}

class ConsultaRecibo {
  const ConsultaRecibo({
    required this.titular,
    required this.codigo,
    required this.historial,
    this.ultimo,
    this.reciboPdfUrl,
  });

  final String titular;
  final String codigo;
  final ReciboPublico? ultimo;
  final String? reciboPdfUrl;
  final List<ReciboPublico> historial;

  factory ConsultaRecibo.fromJson(Map<String, dynamic> json) {
    final cliente = json['cliente'] as Map<String, dynamic>? ?? {};
    return ConsultaRecibo(
      titular: cliente['nombre_completo']?.toString() ?? '',
      codigo: json['codigo_conexion']?.toString() ?? '',
      reciboPdfUrl: json['recibo_pdf_url']?.toString(),
      ultimo: json['ultimo_recibo'] == null
          ? null
          : ReciboPublico.fromJson(
              json['ultimo_recibo'] as Map<String, dynamic>),
      historial: (json['historial'] as List? ?? [])
          .map((item) => ReciboPublico.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
