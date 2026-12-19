import 'package:app_lecturador/features/mantenimientos/presentation/registro_mantenimiento_page.dart';
import 'package:app_lecturador/features/consumos/domain/entities/conexion.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_providers.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_state.dart';
import 'package:app_lecturador/features/consumos/presentation/pages/editar_consumo_page.dart';
import 'package:app_lecturador/features/consumos/presentation/pages/registro_consumo_page.dart';
import 'package:app_lecturador/features/consumos/presentation/pages/ubicacion_conexion_page.dart';
import 'package:app_lecturador/features/consumos/presentation/widgets/month_selector.dart';
import 'package:flutter/material.dart';
import 'observacion_conexion_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ConsumosPage extends ConsumerWidget {
  const ConsumosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Consumos')),
      body: const ConsumosView(),
    );
  }
}

class ConsumosView extends ConsumerStatefulWidget {
  const ConsumosView({super.key});

  @override
  ConsumerState<ConsumosView> createState() => _ConsumosViewState();
}

class _ConsumosViewState extends ConsumerState<ConsumosView> {
  Future<void> _reloadCurrentMonth() async {
    final state = ref.read(consumoNotifierProvider);
    final parts = state.month.split('-');
    await ref.read(consumoNotifierProvider.notifier).loadConsumos(
          year: parts.first,
          month: parts.last,
          direccionId: state.direccionId,
        );
  }

  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      final state = ref.read(consumoNotifierProvider);
      if (state.data.isEmpty && !state.isLoading) {
        _reloadCurrentMonth();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(consumoNotifierProvider);
    final search = ref.watch(consumoSearchProvider).toLowerCase();
    final onlyPending = ref.watch(consumoOnlyPendingProvider);
    final barrio = ref.watch(consumoBarrioProvider);
    final barrioData = state.data
        .where((conexion) =>
            barrio == null || conexion.direccion.claveBarrio == barrio)
        .toList();
    final filteredData = barrioData.where((conexion) {
      final cliente = conexion.cliente.nombreCompleto.toLowerCase();
      final direccion = conexion.direccion.nombre.toLowerCase();
      final matchesSearch =
          cliente.contains(search) || direccion.contains(search);
      final matchesPending = !onlyPending || conexion.lecturaPendiente;
      return matchesSearch && matchesPending;
    }).toList();

    return Container(
      color: const Color(0xFFF4F7FB),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(10),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: MonthSelector(
                        compact: true,
                        selectedMonth: state.month,
                        trailing: _ReadingProgress(
                          registered: barrioData
                              .where((c) => c.tieneLecturaRegistrada)
                              .length,
                          total: barrioData
                              .where(
                                  (c) => c.medidor || c.tieneLecturaRegistrada)
                              .length,
                        ),
                        onChanged: (year, month) {
                          ref
                              .read(consumoNotifierProvider.notifier)
                              .loadConsumos(
                                year: year,
                                month: month,
                                direccionId: state.direccionId,
                              );
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String?>(
                        key: ValueKey(barrio),
                        initialValue: barrio,
                        isDense: true,
                        isExpanded: true,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF243447)),
                        decoration: const InputDecoration(
                          labelText: 'Barrio',
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todos los barrios',
                                overflow: TextOverflow.ellipsis),
                          ),
                          ...{
                            for (final conexion in state.data)
                              conexion.direccion.claveBarrio:
                                  conexion.direccion.nombreBarrio,
                            if (barrio != null)
                              barrio: state.data
                                      .where((c) =>
                                          c.direccion.claveBarrio == barrio)
                                      .map((c) => c.direccion.nombreBarrio)
                                      .firstOrNull ??
                                  barrio,
                          }.entries.map((entry) => DropdownMenuItem<String?>(
                                value: entry.key,
                                child: Text(entry.value,
                                    overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (value) {
                          ref.read(consumoBarrioProvider.notifier).state =
                              value;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _StatusChip(
                      icon: Icons.calendar_today_rounded,
                      label: 'Periodo ${state.month}',
                    ),
                    _StatusChip(
                      icon: Icons.list_alt_rounded,
                      label: '${filteredData.length} visibles',
                    ),
                    _StatusChip(
                      icon: state.error == null
                          ? Icons.cloud_done_rounded
                          : Icons.warning_amber_rounded,
                      label: state.error == null
                          ? 'API conectada'
                          : 'Revisar conexion',
                    ),
                    if (onlyPending)
                      GestureDetector(
                        onTap: () {
                          ref.read(consumoOnlyPendingProvider.notifier).state =
                              false;
                        },
                        child: const _StatusChip(
                          icon: Icons.filter_alt_off_rounded,
                          label: 'Solo faltantes',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  ChoiceChip(
                    label: const Text('Mostrar todos'),
                    selected: !onlyPending,
                    onSelected: (_) => ref
                        .read(consumoOnlyPendingProvider.notifier)
                        .state = false,
                  ),
                  ChoiceChip(
                    label: const Text('Mostrar los que faltan'),
                    selected: onlyPending,
                    onSelected: (_) => ref
                        .read(consumoOnlyPendingProvider.notifier)
                        .state = true,
                  ),
                ]),
                const SizedBox(height: 8),
                _SearchPanel(
                  onChanged: (value) {
                    ref.read(consumoSearchProvider.notifier).state = value;
                  },
                ),
              ],
            ),
          ),
          if (state.isLoading && state.hasLoaded) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          if (state.error != null && state.hasLoaded)
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text(
                  'No se pudo actualizar. Mostrando los ultimos datos cargados.'),
              trailing: IconButton(
                  tooltip: 'Reintentar',
                  icon: const Icon(Icons.refresh),
                  onPressed: _reloadCurrentMonth),
            ),
          const SizedBox(height: 10),
          Container(
            height: MediaQuery.of(context).size.height * 0.62,
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFDCE7F3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(6),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: _Content(
              state: state,
              filteredData: filteredData,
              onRefresh: _reloadCurrentMonth,
              onlyPending: onlyPending,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchPanel extends StatelessWidget {
  const _SearchPanel({
    required this.onChanged,
  });

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      decoration: InputDecoration(
        hintText: 'Buscar cliente o direccion',
        isDense: true,
        prefixIcon: const Icon(Icons.search_rounded, size: 18),
        fillColor: const Color(0xFFF6FAFF),
        filled: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD7E8FF)),
        ),
      ),
      onChanged: onChanged,
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.state,
    required this.filteredData,
    required this.onRefresh,
    required this.onlyPending,
  });

  final ConsumoState state;
  final List<Conexion> filteredData;
  final bool onlyPending;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && !state.hasLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && !state.hasLoaded) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('No se pudo actualizar la lista. Intenta nuevamente.',
            textAlign: TextAlign.center),
        TextButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar')),
      ]));
    }

    if (filteredData.isEmpty) {
      return Center(
          child: Text(
              onlyPending
                  ? 'Completado: no hay lecturas pendientes con estos filtros.'
                  : 'No se encontraron resultados',
              textAlign: TextAlign.center));
    }

    return ListView.separated(
      itemCount: filteredData.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final conexion = filteredData[index];

        return _ConsumoListItem(
          itemIndex: index,
          conexion: conexion,
          currentMonth: state.month,
          onRefresh: onRefresh,
        );
      },
    );
  }
}

class _ConsumoListItem extends StatefulWidget {
  const _ConsumoListItem({
    required this.itemIndex,
    required this.conexion,
    required this.currentMonth,
    required this.onRefresh,
  });

  final int itemIndex;
  final Conexion conexion;
  final String currentMonth;
  final Future<void> Function() onRefresh;

  @override
  State<_ConsumoListItem> createState() => _ConsumoListItemState();
}

class _ConsumoListItemState extends State<_ConsumoListItem> {
  bool _expanded = false;

  Future<void> _openRegistro() async {
    if (!widget.conexion.medidor) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegistroConsumoPage(
          conexionId: widget.conexion.id,
          initialMonth: widget.currentMonth,
          conexion: widget.conexion,
        ),
      ),
    );

    if (saved == true && mounted) {
      await widget.onRefresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La lista de consumos se actualizo correctamente.'),
        ),
      );
    }
  }

  Future<void> _openEdicion() async {
    if (!widget.conexion.medidor) return;
    final lectura = widget.conexion.lectura;
    if (lectura?.id == null) {
      return;
    }

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditConsumoPage(
          consumoId: lectura!.id!,
          conexionId: widget.conexion.id,
          initialMonth: lectura.mes ?? widget.currentMonth,
          conexion: widget.conexion,
        ),
      ),
    );

    if (saved == true && mounted) {
      await widget.onRefresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La lectura editada se actualizo correctamente.'),
        ),
      );
    }
  }

  bool _openingMantenimiento = false;

  Widget _mantenimientoButton() => IconButton.outlined(
        tooltip: 'Registrar mantenimiento',
        icon: const Icon(Icons.build_outlined, size: 18),
        onPressed: _openingMantenimiento
            ? null
            : () async {
                setState(() => _openingMantenimiento = true);
                try {
                  await abrirRegistroMantenimiento(context, widget.conexion);
                } finally {
                  if (mounted) setState(() => _openingMantenimiento = false);
                }
              },
      );

  Future<void> _openMapa() async {
    if (!widget.conexion.direccion.tieneCoordenadas) {
      return;
    }

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => UbicacionConexionScreen(conexion: widget.conexion),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conexion = widget.conexion;
    final lectura = conexion.lectura;
    final isAlternateRow = widget.itemIndex.isOdd;

    final stripeColor =
        isAlternateRow ? const Color(0xFF0F4C81) : const Color(0xFFD8E5F3);
    final cardColor = isAlternateRow ? const Color(0xFFF7FAFF) : Colors.white;
    final addressColor =
        isAlternateRow ? const Color(0xFFEEF4FB) : const Color(0xFFF7FAFD);
    final avatarColor =
        isAlternateRow ? const Color(0xFFDCEAFE) : const Color(0xFFEAF2FF);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isAlternateRow
              ? const Color(0xFFC8DAF0)
              : const Color(0xFFE3EBF3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(7),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 6,
            width: double.infinity,
            color: stripeColor,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: avatarColor,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.person_outline_rounded,
                        color: Color(0xFF0F4C81),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  conexion.cliente.nombreCompleto,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                              if (conexion.tieneLecturaRegistrada) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3F7FB),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${lectura?.consumoActual ?? 0}',
                                    style: const TextStyle(
                                      color: Color(0xFF526074),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Conexion ${conexion.codigo ?? conexion.id}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF6B7280),
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (!conexion.medidor)
                            const Text('Sin medidor: no requiere lectura',
                                style: TextStyle(color: Color(0xFF526074)))
                          else
                            _ReadingStatusBadge(
                              isRegistered: conexion.tieneLecturaRegistrada,
                              label: conexion.tieneLecturaRegistrada
                                  ? 'Lectura registrada'
                                  : conexion.medidor
                                      ? 'Pendiente de registro'
                                      : 'Sin medidor: no requiere lectura',
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: addressColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Color(0xFF6B7280),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          conexion.direccion.descripcionCorta,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF4B5563),
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (!conexion.medidor) ...[
                  if (conexion.observacion?.isNotEmpty == true)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('Observacion: ${conexion.observacion}')),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.edit_note),
                    label: const Text("Anotar observacion"),
                    onPressed: () async {
                      final saved = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  ObservacionConexionPage(conexion: conexion)));
                      if (saved == true && mounted) await widget.onRefresh();
                    },
                  ),
                ] else if (!conexion.tieneLecturaRegistrada) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _openRegistro,
                      icon: const Icon(Icons.add_circle_outline_rounded,
                          size: 18),
                      label: const Text('Registrar lectura'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2F80ED),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: conexion.direccion.tieneCoordenadas
                          ? _openMapa
                          : null,
                      icon: const Icon(Icons.map_outlined, size: 15),
                      label: Text(
                        conexion.direccion.tieneCoordenadas
                            ? 'Mapa'
                            : 'Sin mapa',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F4C81),
                        side: BorderSide(
                          color: conexion.direccion.tieneCoordenadas
                              ? const Color(0xFFBFD4EB)
                              : const Color(0xFFD7E1EC),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                ] else ...[
                  Wrap(
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _openEdicion,
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: const Text('Editar'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE67E22),
                          side: const BorderSide(color: Color(0xFFF1C58F)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton.icon(
                        onPressed: conexion.direccion.tieneCoordenadas
                            ? _openMapa
                            : null,
                        icon: const Icon(Icons.map_outlined, size: 15),
                        label: Text(
                          conexion.direccion.tieneCoordenadas
                              ? 'Mapa'
                              : 'Sin mapa',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F4C81),
                          side: BorderSide(
                            color: conexion.direccion.tieneCoordenadas
                                ? const Color(0xFFBFD4EB)
                                : const Color(0xFFD7E1EC),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      _mantenimientoButton(),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _expanded = !_expanded;
                          });
                        },
                        icon: Icon(
                          _expanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 17,
                        ),
                        label: Text(_expanded ? 'Menos' : 'Ver mas'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF0F4C81),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (!conexion.medidor || !conexion.tieneLecturaRegistrada)
                  Align(
                      alignment: Alignment.centerLeft,
                      child: _mantenimientoButton()),
                if (!conexion.tieneLecturaRegistrada)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _expanded = !_expanded;
                        });
                      },
                      icon: Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 17,
                      ),
                      label: Text(_expanded ? 'Menos' : 'Ver mas'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF0F4C81),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                if (_expanded) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFD),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _InfoPanel(
                          label: 'Codigo',
                          value: conexion.codigo ?? '${conexion.id}',
                          icon: Icons.pin_outlined,
                        ),
                        _InfoPanel(
                          label: 'Recibo',
                          value: conexion.estadoReciboLabel,
                          icon: Icons.receipt_long_outlined,
                        ),
                        _InfoPanel(
                          label: 'Periodo',
                          value: lectura?.mes ?? widget.currentMonth,
                          icon: Icons.calendar_today_outlined,
                        ),
                        if (lectura?.motivoCambio?.isNotEmpty == true)
                          _InfoPanel(
                            label: lectura!.medidorNuevo
                                ? 'Cambio de medidor'
                                : 'Motivo de correccion',
                            value: lectura.motivoCambio!,
                            icon: Icons.edit_note_outlined,
                          ),
                        _InfoPanel(
                          label: 'Documento',
                          value: conexion.cliente.documentoPrincipal,
                          icon: Icons.badge_outlined,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 132,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF6B7280)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF0F4C81)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF0F4C81),
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingProgress extends StatelessWidget {
  const _ReadingProgress({required this.registered, required this.total});

  final int registered;
  final int total;

  @override
  Widget build(BuildContext context) {
    final progress = total > 0 ? (registered / total).clamp(0.0, 1.0) : 0.0;
    final percent = progress == 1 ? 100 : (progress * 100).floor();
    final color =
        progress == 1 ? const Color(0xFF1F9D68) : const Color(0xFF0F4C81);

    return Tooltip(
      message: '$registered de $total lecturas registradas',
      child: Semantics(
        label: 'Avance de lecturas: $percent por ciento',
        child: SizedBox(
          width: 34,
          height: 34,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 3,
                  backgroundColor: const Color(0xFFE4ECF5),
                  color: color,
                ),
              ),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingStatusBadge extends StatelessWidget {
  const _ReadingStatusBadge({
    required this.isRegistered,
    required this.label,
  });

  final bool isRegistered;
  final String label;

  @override
  Widget build(BuildContext context) {
    final background =
        isRegistered ? const Color(0xFFE8F7EF) : const Color(0xFFFFECE9);
    final foreground =
        isRegistered ? const Color(0xFF1F9D68) : const Color(0xFFC44536);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isRegistered ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 14,
            color: foreground,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
