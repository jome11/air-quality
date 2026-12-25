import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/air_quality_models.dart';
import '../../../../core/providers.dart';

class HistoryState {
  final bool isLoading;
  final String? error;
  final String locationId;
  final String timeRange; // '1h', '24h', '7d'
  final List<ReadingModel> readings;

  HistoryState({
    this.isLoading = false,
    this.error,
    this.locationId = 'merkato',
    this.timeRange = '24h',
    this.readings = const [],
  });

  HistoryState copyWith({
    bool? isLoading,
    String? error,
    String? locationId,
    String? timeRange,
    List<ReadingModel>? readings,
  }) {
    return HistoryState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      locationId: locationId ?? this.locationId,
      timeRange: timeRange ?? this.timeRange,
      readings: readings ?? this.readings,
    );
  }
}

class HistoryViewModel extends StateNotifier<HistoryState> {
  final Ref ref;

  HistoryViewModel(this.ref) : super(HistoryState()) {
    fetchReadings();
  }

  void setLocation(String locId) {
    state = state.copyWith(locationId: locId);
    fetchReadings();
  }

  void setTimeRange(String range) {
    state = state.copyWith(timeRange: range);
    fetchReadings();
  }

  Future<void> fetchReadings() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(airQualityRepositoryProvider);
      final now = DateTime.now();
      DateTime from;
      if (state.timeRange == '1h') {
        from = now.subtract(const Duration(hours: 1));
      } else if (state.timeRange == '24h') {
        from = now.subtract(const Duration(hours: 24));
      } else {
        from = now.subtract(const Duration(days: 7));
      }

      final readings = await repo.getReadings(state.locationId, from: from, to: now, limit: 500);
      state = state.copyWith(isLoading: false, readings: readings, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final historyViewModelProvider = StateNotifierProvider<HistoryViewModel, HistoryState>((ref) {
  return HistoryViewModel(ref);
});
