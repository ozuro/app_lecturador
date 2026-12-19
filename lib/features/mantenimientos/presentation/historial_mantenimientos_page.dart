import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/mantenimientos/data/mantenimientos_api.dart';
import 'package:flutter/material.dart';
import 'detalle_mantenimiento_page.dart';

class HistorialMantenimientosPage extends StatefulWidget {
  const HistorialMantenimientosPage(
      {super.key,
      required this.api,
      this.conexiones = const [],
      this.conexionId,
      this.embedded = false});
  final MantenimientosApi api;
  final int? conexionId;
  final bool embedded;
  final List<Conexion> conexiones;
  @override
  State<HistorialMantenimientosPage> createState() =>
      _HistorialMantenimientosPageState();
}

class _HistorialMantenimientosPageState
    extends State<HistorialMantenimientosPage> {
  List<Map<String, dynamic>> _items = [];
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final data = await widget.api.list(widget.conexionId, page);
      if (!mounted) return;
      setState(() {
        _items = (data['data'] as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _page = int.tryParse('${data['current_page']}') ?? page;
        _lastPage = int.tryParse('${data['last_page']}') ?? 1;
        _total = int.tryParse('${data['total']}') ?? _items.length;
      });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.embedded
            ? null
            : AppBar(title: const Text('Historial de mantenimientos')),
        body: RefreshIndicator(
            onRefresh: () => _load(1),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                    widget.conexionId == null
                        ? 'Todos los mantenimientos'
                        : 'Mantenimientos de la conexion',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                const Text('Registros del mas reciente al mas antiguo.'),
                const SizedBox(height: 16),
                if (_loading)
                  const Center(child: CircularProgressIndicator())
                else if (_error) ...[
                  const Text('No se pudo cargar el historial.'),
                  TextButton.icon(
                      onPressed: () => _load(_page),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar')),
                ] else ...[
                  Text('$_total mantenimientos'),
                  const SizedBox(height: 8),
                  if (_items.isEmpty)
                    const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No hay mantenimientos registrados.')),
                  ..._items.map((item) {
                    final conexion = widget.conexiones
                        .where((c) => c.id == item['conexion_id'])
                        .firstOrNull;
                    return Card(
                        child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: const Icon(Icons.build_outlined),
                      title: Text('${item['descripcion'] ?? 'Mantenimiento'}'),
                      subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    'Conexión ${conexion?.codigo ?? item['conexion_id']}'),
                                if (conexion != null)
                                  Text(conexion.nombreCompleto),
                                Text(
                                    '${fechaMantenimiento(item['fecha'])} · ${estadoMantenimiento(item['estado'])}'),
                                Text(montoMantenimiento(item['monto']),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ])),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => DetalleMantenimientoPage(
                              api: widget.api,
                              id: int.parse('${item['id']}'),
                              conexion: conexion))),
                    ));
                  }),
                  if (_lastPage > 1)
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      IconButton(
                          tooltip: 'Página anterior',
                          onPressed: _page > 1 ? () => _load(_page - 1) : null,
                          icon: const Icon(Icons.chevron_left)),
                      Text('Página $_page de $_lastPage'),
                      IconButton(
                          tooltip: 'Página siguiente',
                          onPressed:
                              _page < _lastPage ? () => _load(_page + 1) : null,
                          icon: const Icon(Icons.chevron_right)),
                    ]),
                ],
              ],
            )),
      );
}
