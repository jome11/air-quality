import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/air_quality_models.dart';
import '../../../../core/providers.dart';
import '../../../../core/page_visibility.dart';

class OverviewState {
  final bool isLoading;
  final String? error;
  final List<LocationModel> locations;
  final Map<String, ReadingModel> readings;
  final DateTime lastUpdated;

  OverviewState({
    this.isLoading = false,
    this.error,
    this.locations = const [],
    this.readings = const {},
    DateTime? lastUpdated,
  }) : lastUpdated = lastUpdated ?? DateTime.now();

  OverviewState copyWith({
    bool? isLoading,
    String? error,
    List<LocationModel>? locations,
    Map<String, ReadingModel>? readings,
    DateTime? lastUpdated,
  }) {
    return OverviewState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      locations: locations ?? this.locations,
      readings: readings ?? this.readings,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

class OverviewViewModel extends StateNotifier<OverviewState> {
  final Ref ref;
  Timer? _timer;

  OverviewViewModel(this.ref) : super(OverviewState()) {
    fetchData();
    // 30-second polling interval
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (isPageVisible()) {
        fetchData(silent: true);
      }
    });

    // Page visibility listener
    onPageVisibilityChanged((visible) {
      if (visible) {
        fetchData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> fetchData({bool silent = false}) async {
    if (!silent) state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(airQualityRepositoryProvider);
      final locations = await repo.getLocations();
      final readingsMap = <String, ReadingModel>{};
      for (final loc in locations) {
        if (loc.deviceId != null && loc.deviceId!.isNotEmpty) {
          final reading = await repo.getLatestReading(loc.id);
          if (reading != null) {
            readingsMap[loc.id] = reading;
          }
        }
      }
      state = state.copyWith(
        isLoading: false,
        locations: locations,
        readings: readingsMap,
        lastUpdated: DateTime.now(),
        error: null,
      );
    } catch (e) {
      if (!silent) {
        state = state.copyWith(isLoading: false, error: e.toString());
      }
    }
  }
}

final overviewViewModelProvider = StateNotifierProvider<OverviewViewModel, OverviewState>((ref) {
  return OverviewViewModel(ref);
});
