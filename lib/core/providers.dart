import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import '../repositories/air_quality_repository.dart';

const bool kUseMock = String.fromEnvironment('USE_MOCK', defaultValue: 'false') == 'true';
const String kApiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');

final useMockProvider = Provider<bool>((ref) => kUseMock);
final apiBaseUrlProvider = Provider<String>((ref) => kApiBaseUrl);

final apiClientProvider = Provider<ApiClient>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return ApiClient(baseUrl: baseUrl);
});

final airQualityRepositoryProvider = Provider<AirQualityRepository>((ref) {
  final useMock = ref.watch(useMockProvider);
  final apiClient = ref.watch(apiClientProvider);
  if (useMock) {
    return LocalStorageLocationRepository();
  } else {
    return ApiAirQualityRepository(apiClient: apiClient);
  }
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system);

  void toggleTheme() {
    state = state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
  }

  void setThemeMode(ThemeMode mode) {
    state = mode;
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class AdminKeyNotifier extends StateNotifier<String?> {
  AdminKeyNotifier() : super(null);

  void setKey(String? key) {
    state = key;
  }
}

final adminKeyProvider = StateNotifierProvider<AdminKeyNotifier, String?>((ref) {
  return AdminKeyNotifier();
});
