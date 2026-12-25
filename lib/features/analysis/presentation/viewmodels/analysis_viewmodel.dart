import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/air_quality_models.dart';
import '../../../../core/providers.dart';

class AnalysisState {
  final bool isLoading;
  final String? error;
  final List<String> selectedLocationIds;
  final String timeRange; // '24h', '7d', '30d'
  final AnalysisModel? analysis;

  AnalysisState({
    this.isLoading = false,
    this.error,
    this.selectedLocationIds = const ['merkato', 'aastu'],
    this.timeRange = '7d',
    this.analysis,
  });

  AnalysisState copyWith({
    bool? isLoading,
    String? error,
    List<String>? selectedLocationIds,
    String? timeRange,
    AnalysisModel? analysis,
  }) {
    return AnalysisState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      selectedLocationIds: selectedLocationIds ?? this.selectedLocationIds,
      timeRange: timeRange ?? this.timeRange,
      analysis: analysis ?? this.analysis,
    );
  }
}

class AnalysisViewModel extends StateNotifier<AnalysisState> {
  final Ref ref;
  final Map<String, AnalysisModel> _cache = {};

  AnalysisViewModel(this.ref) : super(AnalysisState()) {
    generateAnalysis();
  }

  void setSelectedLocations(List<String> ids) {
    state = state.copyWith(selectedLocationIds: ids);
  }

  void setTimeRange(String range) {
    state = state.copyWith(timeRange: range);
  }

  Future<void> generateAnalysis({bool forceRegenerate = false}) async {
    if (state.selectedLocationIds.isEmpty) return;
    final cacheKey = '${state.selectedLocationIds.join('_')}_${state.timeRange}';

    if (!forceRegenerate && _cache.containsKey(cacheKey)) {
      state = state.copyWith(analysis: _cache[cacheKey], isLoading: false, error: null);
      return;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(airQualityRepositoryProvider);
      final now = DateTime.now();
      DateTime from;
      if (state.timeRange == '24h') {
        from = now.subtract(const Duration(hours: 24));
      } else if (state.timeRange == '7d') {
        from = now.subtract(const Duration(days: 7));
      } else {
        from = now.subtract(const Duration(days: 30));
      }

      final analysis = await repo.getAnalysis(
        locationIds: state.selectedLocationIds,
        from: from,
        to: now,
      );

      _cache[cacheKey] = analysis;
      state = state.copyWith(isLoading: false, analysis: analysis, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final analysisViewModelProvider = StateNotifierProvider<AnalysisViewModel, AnalysisState>((ref) {
  return AnalysisViewModel(ref);
});
