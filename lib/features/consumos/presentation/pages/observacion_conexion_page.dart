import 'package:app_lecturador/features/consumos/data/datasources/observacion_conexion_api.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:flutter/material.dart';

class ObservacionConexionPage extends StatefulWidget {
  const ObservacionConexionPage({super.key, required this.conexion});
  final Conexion conexion;
  @override
  State<ObservacionConexionPage> createState() =>
      _ObservacionConexionPageState();
}

class _ObservacionConexionPageState extends State<ObservacionConexionPage> {
  late final _controller =
      TextEditingController(text: widget.conexion.observacion);
  bool _saving = false;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    setState(() => _saving = true);
    try {
      await ObservacionConexionApi()
          .guardar(widget.conexion.id, _controller.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'No se pudo guardar la observacion. Intenta nuevamente.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Observacion de la conexion')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text(widget.conexion.nombreCompleto,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const Text(
              'Sin medidor: no requiere lectura. Esta nota se guarda en la conexion y no registra consumo mensual.'),
          const SizedBox(height: 20),
          TextField(
              controller: _controller,
              enabled: !_saving,
              maxLength: 500,
              maxLines: 5,
              decoration: const InputDecoration(
                  labelText: 'Observacion', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: _saving ? null : _guardar,
              child: Text(_saving ? 'Guardando...' : 'Guardar observacion')),
        ]),
      );
}
