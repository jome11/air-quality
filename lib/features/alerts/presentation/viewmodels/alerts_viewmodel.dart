import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/air_quality_models.dart';
import '../../../../core/providers.dart';

class AlertsState {
  final bool isLoading;
  final String? error;
  final String locationId;
  final List<AlertModel> alerts;

  AlertsState({
    this.isLoading = false,
    this.error,
    this.locationId = 'merkato',
    this.alerts = const [],
  });

  AlertsState copyWith({
    bool? isLoading,
    String? error,
    String? locationId,
    List<AlertModel>? alerts,
  }) {
    return AlertsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      locationId: locationId ?? this.locationId,
      alerts: alerts ?? this.alerts,
    );
  }
}

class AlertsViewModel extends StateNotifier<AlertsState> {
  final Ref ref;

  AlertsViewModel(this.ref) : super(AlertsState()) {
    fetchAlerts();
  }

  void setLocation(String locId) {
    state = state.copyWith(locationId: locId);
    fetchAlerts();
  }

  Future<void> fetchAlerts() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(airQualityRepositoryProvider);
      final alerts = await repo.getAlerts(state.locationId, limit: 50);
      state = state.copyWith(isLoading: false, alerts: alerts, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final alertsViewModelProvider = StateNotifierProvider<AlertsViewModel, AlertsState>((ref) {
  return AlertsViewModel(ref);
});
