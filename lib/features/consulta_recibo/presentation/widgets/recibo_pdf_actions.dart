import 'package:app_lecturador/core/config/api_config.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Conserva la ruta del PDF y usa el mismo servidor que la consulta.
Uri reciboPdfUri(String url, {required bool descargar}) {
  final path = Uri.parse(url);
  final base = Uri.parse(ApiConfig.baseUrl);
  return base.replace(
    path: path.path,
    queryParameters: {
      ...path.queryParameters,
      if (descargar) 'descargar': '1',
    }..removeWhere((key, _) => !descargar && key == 'descargar'),
    fragment: '',
  );
}

class ReciboPdfActions extends StatefulWidget {
  const ReciboPdfActions({super.key, required this.url, this.openUrl});

  final String url;
  final Future<bool> Function(Uri)? openUrl;

  @override
  State<ReciboPdfActions> createState() => _ReciboPdfActionsState();
}

class _ReciboPdfActionsState extends State<ReciboPdfActions> {
  bool _opening = false;

  Future<void> _abrir({required bool descargar}) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final uri = reciboPdfUri(widget.url, descargar: descargar);
      final opened = widget.openUrl != null
          ? await widget.openUrl!(uri)
          : await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) throw StateError('No se pudo abrir el recibo');
      if (mounted && descargar) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('La descarga se abrirá en tu navegador.'),
        ));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No se pudo abrir el recibo. Intenta nuevamente.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _opening ? null : () => _abrir(descargar: false),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text('Ver recibo'),
          ),
          FilledButton.icon(
            onPressed: _opening ? null : () => _abrir(descargar: true),
            icon: _opening
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.download_rounded, size: 18),
            label: const Text('Descargar PDF'),
          ),
        ],
      );
}
