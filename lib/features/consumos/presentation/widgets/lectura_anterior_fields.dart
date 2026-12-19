import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:flutter/material.dart';

class LecturaAnteriorFields extends StatefulWidget {
  const LecturaAnteriorFields(
      {super.key, required this.conexion, required this.editing});
  final Conexion conexion;
  final bool editing;
  @override
  State<LecturaAnteriorFields> createState() => LecturaAnteriorFieldsState();
}

class LecturaAnteriorFieldsState extends State<LecturaAnteriorFields> {
  bool manual = false;
  late bool medidorNuevo;
  late int lecturaAnterior;
  String? motivo;
  bool get primera => !widget.editing && widget.conexion.permiteLecturaInicial;
  int get referencia => widget.editing
      ? widget.conexion.lectura?.consumoAnterior ??
          widget.conexion.consumoAnteriorSugerido
      : widget.conexion.consumoAnteriorSugerido;

  @override
  void initState() {
    super.initState();
    medidorNuevo =
        widget.editing && widget.conexion.lectura?.medidorNuevo == true;
    lecturaAnterior = referencia;
  }

  Future<bool> _abrir() async {
    final result = await showDialog<_OpcionesLectura>(
        context: context,
        builder: (_) => _OpcionesDialog(
            config: widget,
            referencia: referencia,
            initial: _OpcionesLectura(
                manual, medidorNuevo, lecturaAnterior, motivo)));
    if (!mounted || result == null) return false;
    setState(() {
      manual = result.manual;
      medidorNuevo = result.medidorNuevo;
      lecturaAnterior = result.anterior;
      motivo = result.motivo;
    });
    return true;
  }

  Future<bool> validar() async {
    if ((primera && !manual && !medidorNuevo) ||
        ((widget.editing || medidorNuevo) && (motivo?.length ?? 0) < 5)) {
      return _abrir();
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
        tooltip: 'Opciones de lectura',
        onPressed: _abrir,
        icon: const Icon(Icons.tune_rounded),
      );
}

class _OpcionesLectura {
  const _OpcionesLectura(
      this.manual, this.medidorNuevo, this.anterior, this.motivo);
  final bool manual;
  final bool medidorNuevo;
  final int anterior;
  final String? motivo;
}

class _OpcionesDialog extends StatefulWidget {
  const _OpcionesDialog(
      {required this.config, required this.referencia, required this.initial});
  final LecturaAnteriorFields config;
  final int referencia;
  final _OpcionesLectura initial;
  @override
  State<_OpcionesDialog> createState() => _OpcionesDialogState();
}

class _OpcionesDialogState extends State<_OpcionesDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _anterior;
  late final TextEditingController _motivo;
  late bool manual;
  late bool medidorNuevo;
  bool get _primera =>
      !widget.config.editing && widget.config.conexion.permiteLecturaInicial;
  int get _referencia => widget.referencia;
  @override
  void initState() {
    super.initState();
    manual = widget.initial.manual;
    medidorNuevo = widget.initial.medidorNuevo;
    _anterior = TextEditingController(text: '${widget.initial.anterior}');
    _motivo = TextEditingController(text: widget.initial.motivo);
  }

  @override
  void dispose() {
    _anterior.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Widget _fields() =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_primera)
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ingresar lectura inicial manual'),
              subtitle:
                  const Text('Solo para el primer registro de este medidor.'),
              value: manual,
              onChanged: medidorNuevo
                  ? null
                  : (value) => setState(() => manual = value)),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Cambio de medidor'),
            subtitle:
                const Text('Actívalo únicamente si se instaló otro medidor.'),
            value: medidorNuevo,
            onChanged: widget.config.editing &&
                    widget.config.conexion.lectura?.medidorNuevo == true
                ? null
                : (value) => setState(() {
                      medidorNuevo = value;
                      manual = false;
                      _anterior.text = value ? '' : '$_referencia';
                    })),
        const SizedBox(height: 8),
        TextFormField(
            controller: _anterior,
            readOnly: !(manual || medidorNuevo),
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: medidorNuevo
                  ? 'Lectura inicial del medidor nuevo'
                  : 'Lectura anterior',
              suffixIcon: Icon(manual || medidorNuevo
                  ? Icons.edit_outlined
                  : Icons.lock_outline),
              helperText: manual || medidorNuevo
                  ? 'Ingresa el valor real del contador al iniciar.'
                  : 'Se conserva automáticamente. Solo cambia al reemplazar el medidor.',
              helperMaxLines: 3,
            ),
            validator: (value) {
              if (_primera && !manual && !medidorNuevo) {
                return 'Activa el ingreso manual de la primera lectura.';
              }
              final number = int.tryParse(value?.trim() ?? '');
              return number == null || number < 0
                  ? 'Ingresa una lectura entera mayor o igual a cero.'
                  : null;
            }),
        if (medidorNuevo || widget.config.editing) ...[
          const SizedBox(height: 16),
          TextFormField(
              controller: _motivo,
              minLines: 2,
              maxLines: 4,
              maxLength: 1000,
              decoration: InputDecoration(
                  labelText: medidorNuevo
                      ? 'Motivo del cambio de medidor'
                      : 'Motivo de la corrección',
                  helperText: medidorNuevo
                      ? 'Describe la falla y por qué se cambió el medidor. Quedará registrado.'
                      : 'Explica por qué se corrige esta lectura.',
                  helperMaxLines: 3),
              validator: (value) => (value?.trim().length ?? 0) < 5
                  ? 'Escribe un motivo de al menos 5 caracteres.'
                  : null),
        ],
      ]);

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Opciones de lectura'),
        content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
                child: Form(key: _form, child: _fields()))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                Navigator.pop(
                    context,
                    _OpcionesLectura(
                        manual,
                        medidorNuevo,
                        int.parse(_anterior.text.trim()),
                        _motivo.text.trim().isEmpty
                            ? null
                            : _motivo.text.trim()));
              },
              child: const Text('Aplicar')),
        ],
      );
}
