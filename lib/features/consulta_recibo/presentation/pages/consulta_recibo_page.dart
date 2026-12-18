import 'package:app_lecturador/features/auth/presentation/pages/login_page.dart';
import 'package:app_lecturador/features/consulta_recibo/data/datasources/consulta_recibo_remote_datasource.dart';
import 'package:app_lecturador/features/consulta_recibo/domain/entities/consulta_recibo.dart';
import 'package:app_lecturador/features/consulta_recibo/presentation/widgets/consulta_resultado.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ConsultaReciboPage extends StatefulWidget {
  const ConsultaReciboPage({super.key, this.dataSource});

  final ConsultaReciboRemoteDataSource? dataSource;

  @override
  State<ConsultaReciboPage> createState() => _ConsultaReciboPageState();
}

class _ConsultaReciboPageState extends State<ConsultaReciboPage> {
  final _formKey = GlobalKey<FormState>();
  final _codigo = TextEditingController();
  late final _source = widget.dataSource ?? ConsultaReciboRemoteDataSource();
  bool _loading = false;
  String? _error;
  ConsultaRecibo? _resultado;

  @override
  void dispose() {
    _codigo.dispose();
    if (widget.dataSource == null) _source.dispose();
    super.dispose();
  }

  Future<void> _consultar() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _resultado = null;
    });
    try {
      final result = await _source.consultar(_codigo.text.trim());
      if (mounted) setState(() => _resultado = result);
    } on ConsultaReciboException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'No se pudo realizar la consulta. Intenta nuevamente.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title:
              const Text('JASS', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            TextButton.icon(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const LoginPage())),
              icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
              label: const Text('Administrador'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 16),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0xFFDCEEF3),
                      child: Icon(Icons.water_drop_rounded,
                          color: Color(0xFF0E5A74), size: 30),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Consulta tu recibo',
                      style:
                          TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text(
                      'Ingresa tu código de conexión para revisar tu saldo e historial de recibos.',
                      style: TextStyle(height: 1.5, color: Color(0xFF526074))),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _codigo,
                              enabled: !_loading,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.search,
                              autofillHints: null,
                              maxLength: 6,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Código de conexión',
                                hintText: 'Ej. 000001',
                                prefixIcon:
                                    Icon(Icons.confirmation_number_outlined),
                                helperText:
                                    'Los 6 dígitos que aparecen en tu recibo',
                              ),
                              validator: (value) =>
                                  RegExp(r'^\d{6}$').hasMatch(value ?? '')
                                      ? null
                                      : 'Ingresa un código de 6 dígitos.',
                              onFieldSubmitted: (_) => _consultar(),
                              onChanged: (_) {
                                if (_resultado != null || _error != null) {
                                  setState(() {
                                    _resultado = null;
                                    _error = null;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _loading ? null : _consultar,
                              icon: _loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : const Icon(Icons.search_rounded),
                              label: Text(_loading
                                  ? 'Consultando…'
                                  : 'Consultar recibo'),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 16),
                              Semantics(
                                  liveRegion: true,
                                  child: Text(_error!,
                                      style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .error))),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_resultado != null) ...[
                    const SizedBox(height: 24),
                    ConsultaResultado(consulta: _resultado!),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}
