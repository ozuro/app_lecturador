import 'cliente.dart';
import 'consumo.dart';
import 'direccion.dart';

class Conexion {
  final int id;
  final String? codigo;
  final String? tipoServicio;
  final String? estado;
  final bool medidor;
  final bool permiteLecturaInicial;
  final String? observacion;

  bool get lecturaPendiente => medidor && !tieneLecturaRegistrada;
  final Cliente cliente;
  final Direccion direccion;
  final Consumo? lectura;
  final List<Consumo> consumos;
  final int consumoAnteriorSugerido;
  final bool tieneLecturaRegistrada;

  Conexion({
    required this.id,
    this.codigo,
    this.tipoServicio,
    this.estado,
    required this.medidor,
    this.permiteLecturaInicial = false,
    this.observacion,
    required this.cliente,
    required this.direccion,
    this.lectura,
    this.consumos = const [],
    this.consumoAnteriorSugerido = 0,
    this.tieneLecturaRegistrada = false,
  });

  String get nombreCompleto => cliente.nombreCompleto;

  Consumo? get ultimoConsumo {
    if (lectura != null) {
      return lectura;
    }
    if (consumos.isNotEmpty) {
      return consumos.first;
    }
    return null;
  }

  String get consumoActualTexto =>
      ultimoConsumo?.consumoActual?.toString() ?? 'Sin lectura';

  String get estadoLecturaLabel =>
      tieneLecturaRegistrada ? 'Lectura registrada' : 'Lectura pendiente';

  String get estadoReciboLabel =>
      ultimoConsumo?.estadoReciboLabel ?? 'Sin recibo';

  factory Conexion.fromJson(Map<String, dynamic> json) {
    final direccionJson = Map<String, dynamic>.from(
      json['direccion'] as Map<String, dynamic>? ?? <String, dynamic>{},
    );
    final ubicacion =
        json['ubicacion'] ?? json['location'] ?? json['coordenadas'];
    if (ubicacion != null && !direccionJson.containsKey('ubicacion')) {
      direccionJson['ubicacion'] = ubicacion;
    }

    final lecturasJson = json['consumos'];
    final consumos = lecturasJson is List
        ? lecturasJson
            .whereType<Map<String, dynamic>>()
            .map(Consumo.fromJson)
            .toList()
        : <Consumo>[];

    final lecturaJson = json['lectura'];
    final lectura = lecturaJson is Map<String, dynamic>
        ? Consumo.fromJson(lecturaJson)
        : consumos.isNotEmpty
            ? consumos.first
            : null;

    return Conexion(
      id: (json['conexion_id'] ?? json['id']) as int,
      codigo: json['codigo']?.toString(),
      tipoServicio: json['tipo_servicio']?.toString(),
      estado: json['estado']?.toString(),
      medidor: json['medidor'] == true ||
          json['medidor'] == 1 ||
          json['medidor'] == '1',
      observacion: json['observacion']?.toString(),
      permiteLecturaInicial: json['permite_lectura_inicial'] == true,
      cliente: Cliente.fromJson(json['cliente'] as Map<String, dynamic>),
      direccion: Direccion.fromJson(direccionJson),
      lectura: lectura,
      consumos: consumos,
      consumoAnteriorSugerido: (json['consumo_anterior_sugerido'] ?? 0) as int,
      tieneLecturaRegistrada: json['tiene_lectura_registrada'] == true ||
          lectura != null ||
          consumos.isNotEmpty,
    );
  }
}
