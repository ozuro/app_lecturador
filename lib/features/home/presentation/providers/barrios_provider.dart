import 'package:app_lecturador/features/consumos/presentation/providers/consumo_repository_provider.dart';
import 'package:app_lecturador/features/home/domain/entities/barrio_resumen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_lecturador/features/consumos/domain/entities/lecturas_resumen.dart';

final resumenBarriosProvider =
    FutureProvider<LecturasResumenEntity>((ref) async {
  final now = DateTime.now();
  final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
  final result =
      await ref.watch(consumosRepositoryProvider).getConexiones(month: month);
  return result;
});

final barriosProvider = FutureProvider<List<BarrioResumen>>((ref) async {
  final result = await ref.watch(resumenBarriosProvider.future);
  return BarrioResumen.agrupar(result.conexiones);
});
