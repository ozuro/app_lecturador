class Direccion {
  final int? id;
  final String nombre;
  final String? barrio;
  final String? calle;
  final String? distrito;
  final double? latitud;
  final double? longitud;

  Direccion({
    this.id,
    required this.nombre,
    this.barrio,
    this.calle,
    this.distrito,
    this.latitud,
    this.longitud,
  });

  String get nombreBarrio => barrio?.trim().isNotEmpty == true
      ? barrio!.trim()
      : nombre.trim().isNotEmpty
          ? nombre.trim()
          : 'Sin barrio';

  String get claveBarrio => nombreBarrio.toLowerCase();

  String get descripcionCorta {
    final nombreCalle = calle?.trim();
    final nombreBarrio = (barrio ?? nombre).trim();
    return [
      if (nombreCalle != null && nombreCalle.isNotEmpty) 'Calle: $nombreCalle',
      if (nombreBarrio.isNotEmpty) 'Barrio: $nombreBarrio',
    ].join(' · ');
  }

  bool get tieneCoordenadas => latitud != null && longitud != null;

  factory Direccion.fromJson(Map<String, dynamic> json) {
    final ubicacion = _parseUbicacion(
      json['ubicacion'] ?? json['location'] ?? json['coordenadas'],
    );

    return Direccion(
      id: json['id'] as int?,
      nombre: json['nombre']?.toString() ??
          json['nombre_barrio']?.toString() ??
          'Sin direccion',
      barrio: json['nombre_barrio']?.toString() ?? json['barrio']?.toString(),
      calle: json['nombre_calle']?.toString(),
      distrito: json['distrito']?.toString(),
      latitud: _toDouble(
            json['latitud'] ??
                json['latitude'] ??
                json['lat'] ??
                json['coordenada_lat'],
          ) ??
          ubicacion?.latitud,
      longitud: _toDouble(
            json['longitud'] ??
                json['longitude'] ??
                json['lng'] ??
                json['lon'] ??
                json['coordenada_lng'],
          ) ??
          ubicacion?.longitud,
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value.toString());
  }

  static _Coordenadas? _parseUbicacion(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is Map<String, dynamic>) {
      return _fromPair(
        _toDouble(
          value['latitud'] ?? value['latitude'] ?? value['lat'],
        ),
        _toDouble(
          value['longitud'] ??
              value['longitude'] ??
              value['lng'] ??
              value['lon'],
        ),
      );
    }

    if (value is Iterable) {
      final items = value.toList();
      if (items.length < 2) {
        return null;
      }
      return _fromPair(_toDouble(items[0]), _toDouble(items[1]));
    }

    final text = value.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'null') {
      return null;
    }

    final parts = text
        .replaceAll(RegExp(r'[\[\]\(\)]'), '')
        .replaceAll(';', ',')
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.length < 2) {
      return null;
    }

    return _fromPair(_toDouble(parts[0]), _toDouble(parts[1]));
  }

  static _Coordenadas? _fromPair(double? latitud, double? longitud) {
    if (latitud == null || longitud == null) {
      return null;
    }
    return _Coordenadas(latitud, longitud);
  }
}

class _Coordenadas {
  const _Coordenadas(this.latitud, this.longitud);

  final double latitud;
  final double longitud;
}
