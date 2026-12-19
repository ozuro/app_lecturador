import 'package:app_lecturador/features/home/presentation/providers/barrios_provider.dart';
import 'package:app_lecturador/features/home/presentation/providers/home_provider.dart';
import 'package:app_lecturador/features/home/presentation/widgets/barrios_section.dart';
import 'package:app_lecturador/features/home/presentation/widgets/home_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    this.onOpenConsumos,
    this.onOpenPendingConsumos,
    this.onOpenBarrio,
  });

  final ValueChanged<String>? onOpenBarrio;
  final VoidCallback? onOpenConsumos;
  final Future<void> Function(String month)? onOpenPendingConsumos;

  static const String title = 'Sistema JASS Capachica';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reporteHome = ref.watch(reporteHomeProvider);
    final barrios = ref.watch(barriosProvider);
    final resumen = barrios.valueOrNull;
    final registradas = resumen?.fold<int>(0, (sum, b) => sum + b.registradas);
    final faltantes = resumen?.fold<int>(0, (sum, b) => sum + b.faltantes);
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final hasError = reporteHome.error != null;
    final theme = Theme.of(context);

    return Container(
      color: const Color(0xFFF4F8FB),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const HomeSectionIntro(
                    badge: 'Resumen',
                    title: 'Vista principal',
                    subtitle:
                        'Todo el estado del sistema en una vista mas limpia.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      HomeMetricCard(
                        title: 'Conexiones',
                        subtitle: 'API principal',
                        icon: Icons.people_alt_rounded,
                        accentColor: const Color(0xFF0F4C81),
                        value: reporteHome.isLoading
                            ? '...'
                            : reporteHome.cantidadConexiones.toString(),
                        onTap: onOpenConsumos,
                      ),
                      HomeMetricCard(
                        title: 'Registradas',
                        subtitle: 'Mes actual',
                        icon: Icons.edit_note_rounded,
                        accentColor: const Color(0xFF1F9D68),
                        value: barrios.hasError
                            ? '-'
                            : registradas?.toString() ?? '...',
                        onTap: onOpenConsumos,
                      ),
                      HomeMetricCard(
                        title: 'Faltantes',
                        subtitle: 'Mes actual',
                        icon: Icons.pending_actions_rounded,
                        accentColor: const Color(0xFFC44536),
                        value: barrios.hasError
                            ? '-'
                            : faltantes?.toString() ?? '...',
                        onTap: onOpenPendingConsumos == null
                            ? null
                            : () {
                                onOpenPendingConsumos!(month);
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  BarriosSection(onOpenBarrio: onOpenBarrio),
                  if (hasError) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4F2),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFF2C1BA)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFC44536),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              reporteHome.error!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF7A271A),
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
