import 'package:app_lecturador/features/consumos/domain/entities/lecturas_resumen.dart';
import 'package:app_lecturador/features/consumos/domain/repositories/consumo_repository.dart';
import 'package:app_lecturador/features/consumos/presentation/providers/consumo_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ConsumoNotifier extends StateNotifier<ConsumoState> {
  final ConsumosRepository repository;
  int _loadVersion = 0;

  void applyResumen(LecturasResumenEntity result) {
    _loadVersion++;
    state = state.copyWith(
      isLoading: false,
      hasLoaded: true,
      error: null,
      clearDireccionId: true,
      data: result.conexiones,
      direcciones: result.direcciones,
      totalConexiones: result.total,
      lecturasRegistradas: result.conLectura,
      lecturasFaltantes: result.sinLectura,
      month: result.month,
    );
  }

  ConsumoNotifier(this.repository) : super(ConsumoState.initial());

  Future<void> loadConsumos({
    required String year,
    required String month,
    String? direccionId,
  }) async {
    final version = ++_loadVersion;
    final formattedMonth = '$year-${month.padLeft(2, '0')}';
    final sameDataset = state.hasLoaded &&
        state.month == formattedMonth &&
        state.direccionId == direccionId;

    state = state.copyWith(
      isLoading: true,
      hasLoaded: sameDataset,
      data: sameDataset ? state.data : [],
      totalConexiones: sameDataset ? state.totalConexiones : 0,
      lecturasRegistradas: sameDataset ? state.lecturasRegistradas : 0,
      lecturasFaltantes: sameDataset ? state.lecturasFaltantes : 0,
      error: null,
      month: formattedMonth,
      direccionId: direccionId,
      clearDireccionId: direccionId == null,
    );

    try {
      final result = await repository.getConexiones(
        month: formattedMonth,
        direccionId: direccionId,
      );

      if (!mounted || version != _loadVersion) return;
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        data: result.conexiones,
        direcciones: result.direcciones,
        totalConexiones: result.total,
        lecturasRegistradas: result.conLectura,
        lecturasFaltantes: result.sinLectura,
        month: result.month.isNotEmpty ? result.month : formattedMonth,
      );
    } catch (e) {
      if (!mounted || version != _loadVersion) return;
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> buscarPorDni(String dni) async {
    state = state.copyWith(
      isSearching: true,
      clearSearchError: true,
      clearSearchResult: true,
    );

    try {
      final result = await repository.buscarPorDni(dni);
      state = state.copyWith(
        isSearching: false,
        searchResult: result,
      );
    } catch (e) {
      state = state.copyWith(
        isSearching: false,
        searchError: e.toString(),
      );
    }
  }

  void clearSearch() {
    state = state.copyWith(
      clearSearchError: true,
      clearSearchResult: true,
      isSearching: false,
    );
  }
}
