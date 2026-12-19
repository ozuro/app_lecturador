import 'package:app_lecturador/features/home/presentation/providers/barrios_provider.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_providers.dart';
import 'package:app_lecturador/features/mantenimientos/data/mantenimientos_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'registro_mantenimiento_page.dart';
import 'historial_mantenimientos_page.dart';

class MantenimientosView extends ConsumerStatefulWidget {
  const MantenimientosView({super.key});

  @override
  ConsumerState<MantenimientosView> createState() => MantenimientosViewState();
}

class MantenimientosViewState extends ConsumerState<MantenimientosView> {
  final _api = MantenimientosApi();
  int? _selectedId;
  Conexion? _selectedConexion;

  List<Conexion> get _conexiones =>
      ref.read(resumenBarriosProvider).valueOrNull?.conexiones ??
      ref.read(consumoNotifierProvider).data;
  String? _error;
  Map<String, dynamic>? _draft;

  @override
  void initState() {
    super.initState();
    _restoreDraft();
  }

  Future<void> _restoreDraft() async {
    try {
      final draft = await _api.readDraft();
      if (mounted) setState(() => _draft = draft);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  static String _message(Object e) =>
      e.toString().replaceFirst('Exception: ', '');

  Future<void> refresh() async {
    ref.invalidate(resumenBarriosProvider);
    await _restoreDraft();
  }

  void _select(int id) => setState(() {
        _selectedId = id;
        _selectedConexion = _conexiones.where((c) => c.id == id).firstOrNull;
      });

  Future<void> _history() async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            HistorialMantenimientosPage(api: _api, conexiones: _conexiones)));
    if (mounted) await _restoreDraft();
  }

  Future<void> _register() async {
    final id = _selectedId;
    if (id == null && _draft == null) return;
    final effectiveId = _draft?['conexion_id'] ?? id;
    Conexion? conexion =
        _selectedConexion?.id == effectiveId ? _selectedConexion : null;
    for (final item in _conexiones) {
      if (item.id == effectiveId) {
        conexion = item;
        break;
      }
    }
    final result = await Navigator.of(context).push<int>(MaterialPageRoute(
      builder: (_) => RegistroMantenimientoPage(
          api: _api, conexionId: id, conexion: conexion, draft: _draft),
    ));
    if (!mounted) return;
    await _restoreDraft();
    if (!mounted) return;
    if (result != null) _select(result);
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resumen = ref.watch(resumenBarriosProvider);
    final conexiones = resumen.valueOrNull?.conexiones ??
        ref.watch(consumoNotifierProvider).data;
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          if (_draft != null)
            Card(
                child: ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title:
                  Text('Envío pendiente · conexión ${_draft!['conexion_id']}'),
              subtitle: const Text(
                  'Retoma el registro con el mismo UUID y contenido.'),
              trailing: TextButton(
                  onPressed: _register, child: const Text('Retomar')),
            )),
          Autocomplete<Conexion>(
            optionsBuilder: (value) {
              final text = value.text.trim().toLowerCase();
              if (text.isEmpty) {
                return const Iterable<Conexion>.empty();
              }
              return conexiones.where((c) =>
                  '${c.codigo ?? ''} ${c.nombreCompleto} ${c.cliente.documentoPrincipal}'
                      .toLowerCase()
                      .contains(text));
            },
            displayStringForOption: (c) =>
                '${c.codigo ?? c.id.toString()} - ${c.nombreCompleto}',
            onSelected: (conexion) => setState(() {
              _selectedId = conexion.id;
              _selectedConexion = conexion;
            }),
            fieldViewBuilder: (context, controller, focus, onSubmit) =>
                TextField(
              controller: controller,
              focusNode: focus,
              onChanged: (_) {
                if (_selectedId != null) {
                  setState(() {
                    _selectedId = null;
                    _selectedConexion = null;
                  });
                }
              },
              decoration: InputDecoration(
                labelText: 'Buscar conexion por cliente o codigo',
                hintText: 'Escribe para filtrar las conexiones',
                prefixIcon: const Icon(Icons.search),
                helperText: resumen.isLoading && conexiones.isEmpty
                    ? 'Cargando conexiones...'
                    : null,
              ),
            ),
          ),
          if (resumen.hasError && conexiones.isEmpty)
            TextButton.icon(
                onPressed: () => ref.invalidate(resumenBarriosProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar carga de conexiones')),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _selectedId == null && _draft == null ? null : _register,
            icon: const Icon(Icons.add),
            label: Text(_draft != null
                ? 'Retomar envío pendiente'
                : 'Registrar mantenimiento'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
              onPressed: _history,
              icon: const Icon(Icons.history_rounded),
              label: const Text('Historial de mantenimientos')),
          if (_error != null)
            Padding(
                padding: const EdgeInsets.only(top: 16), child: Text(_error!)),
        ],
      ),
    );
  }
}
