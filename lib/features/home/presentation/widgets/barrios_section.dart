import 'package:app_lecturador/features/home/presentation/providers/barrios_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BarriosSection extends ConsumerWidget {
  const BarriosSection({super.key, this.onOpenBarrio});
  final ValueChanged<String>? onOpenBarrio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Lecturas por barrio',
          style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 6),
      Text(
          'Mes actual: ${now.month.toString().padLeft(2, '0')}/${now.year}. Selecciona un barrio para registrar sus lecturas pendientes.'),
      const SizedBox(height: 12),
      ref.watch(barriosProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Column(children: [
              const Text('No se pudieron cargar los barrios.'),
              TextButton(
                  onPressed: () => ref.invalidate(resumenBarriosProvider),
                  child: const Text('Reintentar')),
            ]),
            data: (barrios) => barrios.isEmpty
                ? const Text('No hay conexiones para este mes.')
                : LayoutBuilder(
                    builder: (context, constraints) => Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: barrios
                              .map((barrio) => SizedBox(
                                    width: constraints.maxWidth >= 600
                                        ? (constraints.maxWidth - 12) / 2
                                        : constraints.maxWidth,
                                    child: Card(
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: onOpenBarrio == null
                                            ? null
                                            : () => onOpenBarrio!(barrio.clave),
                                        child: Padding(
                                          padding: const EdgeInsets.all(18),
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(children: [
                                                  const Icon(Icons
                                                      .location_city_rounded),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                      child: Text(barrio.nombre,
                                                          style: Theme.of(
                                                                  context)
                                                              .textTheme
                                                              .titleMedium)),
                                                  const Icon(Icons
                                                      .chevron_right_rounded),
                                                ]),
                                                const SizedBox(height: 8),
                                                Text(
                                                    '${barrio.total} conexiones'),
                                                const SizedBox(height: 16),
                                                LinearProgressIndicator(
                                                    value: barrio
                                                                .lecturasRequeridas ==
                                                            0
                                                        ? 1
                                                        : barrio.registradas /
                                                            barrio
                                                                .lecturasRequeridas),
                                                const SizedBox(height: 10),
                                                Wrap(
                                                    spacing: 16,
                                                    runSpacing: 6,
                                                    children: [
                                                      if (barrio.sinMedidor > 0)
                                                        Text(
                                                            "${barrio.sinMedidor} sin medidor: no requieren lectura"),
                                                      Text(
                                                          '${barrio.registradas} realizadas',
                                                          style: const TextStyle(
                                                              color: Color(
                                                                  0xFF18794E))),
                                                      Text(
                                                          barrio.faltantes == 0
                                                              ? 'Completado'
                                                              : '${barrio.faltantes} faltantes',
                                                          style: TextStyle(
                                                              color: barrio
                                                                          .faltantes ==
                                                                      0
                                                                  ? const Color(
                                                                      0xFF18794E)
                                                                  : const Color(
                                                                      0xFFC44536))),
                                                    ]),
                                              ]),
                                        ),
                                      ),
                                    ),
                                  ))
                              .toList(),
                        )),
          ),
    ]);
  }
}
