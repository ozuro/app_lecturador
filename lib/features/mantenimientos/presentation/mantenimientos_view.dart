import 'package:app_lecturador/features/consumos/presentation/providers/consumo_providers.dart';
import 'package:app_lecturador/features/mantenimientos/data/mantenimientos_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class MantenimientosView extends ConsumerStatefulWidget {
  const MantenimientosView({super.key});

  @override
  ConsumerState<MantenimientosView> createState() => MantenimientosViewState();
}

class MantenimientosViewState extends ConsumerState<MantenimientosView> {
  final _api = MantenimientosApi();
  final _conexion = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  int? _selectedId;
  int _page = 1;
  int _lastPage = 1;
  int _requestId = 0;
  bool _loading = false;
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
    if (_selectedId != null) await _load(1);
  }

  Future<void> _load(int page) async {
    final id = _selectedId;
    if (id == null) return;
    final request = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _api.list(id, page);
      if (!mounted || request != _requestId) return;
      setState(() {
        _items = (result['data'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _page = int.tryParse('${result['current_page']}') ?? page;
        _lastPage = int.tryParse('${result['last_page']}') ?? page;
      });
    } catch (e) {
      if (mounted && request == _requestId) {
        setState(() => _error = _message(e));
      }
    } finally {
      if (mounted && request == _requestId) setState(() => _loading = false);
    }
  }

  void _select(int id) {
    setState(() {
      _selectedId = id;
      _conexion.text = '$id';
      _items = [];
    });
    _load(1);
  }

  Future<void> _register() async {
    final id = _selectedId;
    if (id == null && _draft == null) return;
    final result = await Navigator.of(context).push<int>(MaterialPageRoute(
      builder: (_) => _RegistroPage(api: _api, conexionId: id, draft: _draft),
    ));
    if (!mounted) return;
    await _restoreDraft();
    if (!mounted) return;
    if (result != null) _select(result);
  }

  Future<void> _detail(int id) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _DetallePage(api: _api, id: id),
    ));
  }

  @override
  void dispose() {
    _api.dispose();
    _conexion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final conexiones = ref.watch(consumoNotifierProvider).data;
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          const Card(
              child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
                'Mantenimientos independientes\nLos cargos quedan pendientes de facturación. No se generan recibos ni se registran pagos.'),
          )),
          const SizedBox(height: 12),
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
          if (conexiones.isNotEmpty)
            Autocomplete<int>(
              optionsBuilder: (value) {
                final text = value.text.toLowerCase();
                return conexiones
                    .where((c) =>
                        '${c.id} ${c.codigo ?? ''} ${c.nombreCompleto}'
                            .toLowerCase()
                            .contains(text))
                    .map((c) => c.id);
              },
              displayStringForOption: (id) {
                final c = conexiones.firstWhere((c) => c.id == id);
                return '${c.codigo ?? c.id.toString()} · ${c.nombreCompleto}';
              },
              onSelected: _select,
              fieldViewBuilder: (context, controller, focus, onSubmit) =>
                  TextField(
                controller: controller,
                focusNode: focus,
                decoration: const InputDecoration(
                    labelText: 'Buscar conexión por cliente o código',
                    prefixIcon: Icon(Icons.search)),
              ),
            ),
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: TextField(
              controller: _conexion,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'ID de conexión',
                  helperText: 'También puedes ingresar el ID directamente'),
              onSubmitted: (_) => _consult(),
            )),
            const SizedBox(width: 8),
            FilledButton(
                onPressed: _loading ? null : _consult,
                child: const Text('Consultar')),
          ]),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _selectedId == null && _draft == null ? null : _register,
            icon: const Icon(Icons.add),
            label: Text(_draft != null
                ? 'Retomar envío pendiente'
                : 'Registrar mantenimiento'),
          ),
          const SizedBox(height: 16),
          if (_selectedId != null)
            Text('Historial · conexión $_selectedId',
                style: Theme.of(context).textTheme.titleMedium),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator())),
          if (_error != null) ...[
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            TextButton(
                onPressed: _loading ? null : refresh,
                child: const Text('Reintentar consulta')),
          ],
          if (!_loading &&
              _error == null &&
              _selectedId != null &&
              _items.isEmpty)
            const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'No hay mantenimientos registrados para esta conexión.')),
          if (!_loading && _error == null)
            ..._items.map((item) => Card(
                    child: ListTile(
                  leading: const Icon(Icons.build_outlined),
                  title: Text('${item['descripcion'] ?? 'Mantenimiento'}'),
                  subtitle: Text(
                      '${item['fecha'] ?? ''}\n${_estado(item['estado'])}'),
                  isThreeLine: true,
                  trailing: Text('S/ ${item['monto'] ?? ''}'),
                  onTap: () => _detail(int.parse('${item['id']}')),
                ))),
          if (_selectedId != null && _error == null && _lastPage > 1)
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(
                  onPressed:
                      _loading || _page <= 1 ? null : () => _load(_page - 1),
                  icon: const Icon(Icons.chevron_left)),
              Text('Página $_page de $_lastPage'),
              IconButton(
                  onPressed: _loading || _page >= _lastPage
                      ? null
                      : () => _load(_page + 1),
                  icon: const Icon(Icons.chevron_right)),
            ]),
          const SizedBox(height: 16),
          const Text(
              'Requiere directiva activa y permisos de Consumo: admin.consumo.index para consultar y admin.consumo.store para registrar.',
              style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  void _consult() {
    final id = int.tryParse(_conexion.text.trim());
    if (id == null || id <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ingresa un ID de conexión válido.')));
      return;
    }
    _select(id);
  }
}

String _estado(dynamic value) => value == 'pendiente_facturacion'
    ? 'Pendiente de facturación'
    : '${value ?? 'Sin estado'}';

class _RegistroPage extends StatefulWidget {
  const _RegistroPage({required this.api, this.conexionId, this.draft});
  final MantenimientosApi api;
  final int? conexionId;
  final Map<String, dynamic>? draft;
  @override
  State<_RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends State<_RegistroPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _descripcion;
  late final TextEditingController _monto;
  late DateTime _fecha;
  Map<String, dynamic>? _body;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _body = widget.draft == null ? null : Map.of(widget.draft!);
    _descripcion =
        TextEditingController(text: _body?['descripcion'] as String?);
    _monto = TextEditingController(text: _body?['monto'] as String?);
    _fecha = DateTime.tryParse('${_body?['fecha']}') ?? DateTime.now();
  }

  @override
  void dispose() {
    _descripcion.dispose();
    _monto.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !_form.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      _body ??= {
        'conexion_id': widget.conexionId,
        'clave_registro': MantenimientosApi.newUuid(),
        'descripcion': _descripcion.text.trim(),
        'fecha': DateFormat('yyyy-MM-dd').format(_fecha),
        'monto': double.parse(_monto.text.trim().replaceAll(',', '.'))
            .toStringAsFixed(2),
      };
      await widget.api.saveDraft(_body);
      await widget.api.register(Map.of(_body!));
      await widget.api.saveDraft(null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Mantenimiento registrado. Pendiente de facturación.')));
      Navigator.of(context).pop(_body!['conexion_id'] as int);
    } catch (e) {
      if (mounted) setState(() => _error = MantenimientosViewState._message(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _discard() async {
    final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Descartar envío pendiente'),
              content: const Text(
                  'El servidor podría haber registrado este mantenimiento aunque no recibieras respuesta. Consulta el historial antes de crear otro para evitar duplicados. ¿Descartar los datos y el UUID guardados?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Conservar')),
                TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Descartar')),
              ],
            ));
    if (discard != true || !mounted) return;
    setState(() => _sending = true);
    try {
      await widget.api.saveDraft(null);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = MantenimientosViewState._message(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = _sending || _body != null;
    return PopScope(
      canPop: !_sending,
      child: Scaffold(
        appBar: AppBar(title: const Text('Registrar mantenimiento')),
        body: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(20), children: [
              Text('Conexión ${_body?['conexion_id'] ?? widget.conexionId}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descripcion,
                enabled: !locked,
                minLines: 2,
                maxLines: 5,
                maxLength: 1000,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (value) => (value?.trim().length ?? 0) < 5 ||
                        (value?.trim().length ?? 0) > 1000
                    ? 'Escribe entre 5 y 1000 caracteres.'
                    : null,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: locked
                    ? null
                    : () async {
                        final now = DateTime.now();
                        final date = await showDatePicker(
                            context: context,
                            initialDate: _fecha,
                            firstDate: DateTime(1900),
                            lastDate: DateTime(now.year, now.month, now.day));
                        if (date != null && mounted) {
                          setState(() => _fecha = date);
                        }
                      },
                icon: const Icon(Icons.calendar_today),
                label:
                    Text('Fecha: ${DateFormat('dd/MM/yyyy').format(_fecha)}'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _monto,
                enabled: !locked,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Monto (S/)', hintText: '15.50'),
                validator: (value) {
                  final text = (value ?? '').trim().replaceAll(',', '.');
                  final amount = double.tryParse(text);
                  return !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
                          amount == null ||
                          !amount.isFinite ||
                          amount <= 0
                      ? 'Ingresa un monto mayor a cero con hasta 2 decimales.'
                      : null;
                },
              ),
              const SizedBox(height: 20),
              if (_body != null)
                const Text(
                    'El contenido está bloqueado para reintentar con el mismo UUID. Puedes volver al historial sin perder el envío pendiente.'),
              if (_error != null)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(_error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error))),
              FilledButton.icon(
                  onPressed: _sending ? null : _send,
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(
                      _body == null ? 'Registrar' : 'Reintentar mismo envío')),
              if (_body != null)
                TextButton(
                    onPressed: _sending ? null : _discard,
                    child: const Text('Descartar envío pendiente')),
              const SizedBox(height: 12),
              const Text(
                  'Estado: pendiente de facturación. Este registro no genera recibos ni registra pagos.'),
            ])),
      ),
    );
  }
}

class _DetallePage extends StatefulWidget {
  const _DetallePage({required this.api, required this.id});
  final MantenimientosApi api;
  final int id;
  @override
  State<_DetallePage> createState() => _DetallePageState();
}

class _DetallePageState extends State<_DetallePage> {
  late Future<Map<String, dynamic>> _future;
  @override
  void initState() {
    super.initState();
    _future = widget.api.detail(widget.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Detalle del mantenimiento')),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(MantenimientosViewState._message(snapshot.error!)),
                        TextButton(
                            onPressed: () => setState(
                                () => _future = widget.api.detail(widget.id)),
                            child: const Text('Reintentar')),
                      ])));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            return ListView(padding: const EdgeInsets.all(20), children: [
              Text('${data['descripcion'] ?? ''}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 20),
              Text(
                  'Registro: ${data['id']}\nConexión: ${data['conexion_id']}\nFecha: ${data['fecha']}\nMonto: S/ ${data['monto']}\nEstado: ${_estado(data['estado'])}\nUUID: ${data['clave_registro'] ?? ''}',
                  style: const TextStyle(height: 1.8)),
              const SizedBox(height: 20),
              const Text('La API no genera recibos ni registra pagos.'),
            ]);
          },
        ),
      );
}
