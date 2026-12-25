import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/air_quality_models.dart';
import '../../../../core/providers.dart';

class CompareState {
  final bool isLoading;
  final String? error;
  final String timeRange; // '24h', '7d', '30d'
  final List<String> selectedLocationIds;
  final CompareResponseModel? compareData;

  CompareState({
    this.isLoading = false,
    this.error,
    this.timeRange = '24h',
    this.selectedLocationIds = const ['merkato', 'aastu'],
    this.compareData,
  });

  CompareState copyWith({
    bool? isLoading,
    String? error,
    String? timeRange,
    List<String>? selectedLocationIds,
    CompareResponseModel? compareData,
  }) {
    return CompareState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      timeRange: timeRange ?? this.timeRange,
      selectedLocationIds: selectedLocationIds ?? this.selectedLocationIds,
      compareData: compareData ?? this.compareData,
    );
  }
}

class CompareViewModel extends StateNotifier<CompareState> {
  final Ref ref;

  CompareViewModel(this.ref) : super(CompareState()) {
    fetchCompare();
  }

  void setTimeRange(String range) {
    state = state.copyWith(timeRange: range);
    fetchCompare();
  }

  void setSelectedLocations(List<String> ids) {
    state = state.copyWith(selectedLocationIds: ids);
    fetchCompare();
  }

  Future<void> fetchCompare() async {
    if (state.selectedLocationIds.isEmpty) return;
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

      final data = await repo.compareLocations(
        locationIds: state.selectedLocationIds,
        from: from,
        to: now,
        bucket: state.timeRange == '24h' ? 'hour' : 'day',
      );

      state = state.copyWith(
        isLoading: false,
        compareData: data,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final compareViewModelProvider = StateNotifierProvider<CompareViewModel, CompareState>((ref) {
  return CompareViewModel(ref);
});
