import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/mantenimientos/data/mantenimientos_api.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'widgets/datos_conexion_mantenimiento.dart';

Future<int?> abrirRegistroMantenimiento(
    BuildContext context, Conexion conexion) async {
  final api = MantenimientosApi();
  try {
    final draft = await api.readDraft();
    if (!context.mounted) return null;
    if (draft != null && draft['conexion_id'] != conexion.id) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Hay un envio pendiente de otra conexion. Retomalo desde Mantenimientos antes de crear otro registro.')));
      return null;
    }
    return await Navigator.of(context).push<int>(MaterialPageRoute(
        builder: (_) => RegistroMantenimientoPage(
            api: api,
            conexionId: conexion.id,
            conexion: conexion,
            draft: draft)));
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'No se pudo abrir el formulario de mantenimiento. Intenta nuevamente.')));
    }
    return null;
  } finally {
    api.dispose();
  }
}

class RegistroMantenimientoPage extends StatefulWidget {
  const RegistroMantenimientoPage(
      {super.key,
      required this.api,
      this.conexionId,
      this.conexion,
      this.draft});
  final MantenimientosApi api;
  final int? conexionId;
  final Conexion? conexion;
  final Map<String, dynamic>? draft;
  @override
  State<RegistroMantenimientoPage> createState() =>
      RegistroMantenimientoPageState();
}

class RegistroMantenimientoPageState extends State<RegistroMantenimientoPage> {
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
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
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
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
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
              if (widget.conexion != null &&
                  widget.conexion!.id ==
                      (_body?['conexion_id'] ?? widget.conexionId))
                DatosConexionMantenimiento(conexion: widget.conexion!)
              else
                Text('Conexion ${_body?['conexion_id'] ?? widget.conexionId}',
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
