import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../models/air_quality_models.dart';
import '../../../../core/providers.dart';
import '../../data/place_search_repository.dart';

class LocationsState {
  final bool isLoading;
  final String? error;
  final List<LocationModel> locations;
  final List<GeocodeModel> searchResults;
  final bool isSearching;
  final String? searchError;
  final DateTime? lastSubmissionTime;

  LocationsState({
    this.isLoading = false,
    this.error,
    this.locations = const [],
    this.searchResults = const [],
    this.isSearching = false,
    this.searchError,
    this.lastSubmissionTime,
  });

  LocationsState copyWith({
    bool? isLoading,
    String? error,
    List<LocationModel>? locations,
    List<GeocodeModel>? searchResults,
    bool? isSearching,
    String? searchError,
    DateTime? lastSubmissionTime,
  }) {
    return LocationsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      locations: locations ?? this.locations,
      searchResults: searchResults ?? this.searchResults,
      isSearching: isSearching ?? this.isSearching,
      searchError: searchError,
      lastSubmissionTime: lastSubmissionTime ?? this.lastSubmissionTime,
    );
  }
}

final placeSearchRepoProvider = Provider<PlaceSearchRepository>((ref) {
  return NominatimBrowserRepository();
});

class LocationsViewModel extends StateNotifier<LocationsState> {
  final Ref ref;

  LocationsViewModel(this.ref) : super(LocationsState()) {
    fetchLocations();
  }

  Future<void> fetchLocations() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final repo = ref.read(airQualityRepositoryProvider);
      final locations = await repo.getLocations();
      state = state.copyWith(isLoading: false, locations: locations, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> searchPlaces(String query, {bool searchWorldwide = false}) async {
    if (query.trim().isEmpty) {
      state = state.copyWith(searchResults: [], searchError: 'Please enter a search query.');
      return;
    }
    state = state.copyWith(isSearching: true, searchError: null);
    try {
      final placeRepo = ref.read(placeSearchRepoProvider);
      final results = await placeRepo.search(query, searchWorldwide: searchWorldwide);
      state = state.copyWith(
        isSearching: false,
        searchResults: results,
        searchError: results.isEmpty ? 'No places found. Try a different name or tap the map to place a pin.' : null,
      );
    } catch (e) {
      state = state.copyWith(
        isSearching: false,
        searchResults: [],
        searchError: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<String?> addLocationPublic({
    required String name,
    required String type,
    required String description,
    required String notes,
    required double lat,
    required double lng,
    required String honeypot,
  }) async {
    if (honeypot.isNotEmpty) {
      return 'Spam detected.';
    }

    if (state.lastSubmissionTime != null) {
      final diff = DateTime.now().difference(state.lastSubmissionTime!).inSeconds;
      if (diff < 10) {
        return 'Please wait ${10 - diff} seconds before adding another location.';
      }
    }

    final trimmedName = name.trim();
    if (trimmedName.length < 2 || trimmedName.length > 60) {
      return 'Name must be between 2 and 60 characters.';
    }
    if (lat < -90.0 || lat > 90.0 || lng < -180.0 || lng > 180.0) {
      return 'Invalid coordinates. Latitude must be between -90 and 90, Longitude between -180 and 180.';
    }
    if (notes.length > 500) {
      return 'Surrounding notes cannot exceed 500 characters.';
    }

    try {
      final repo = ref.read(airQualityRepositoryProvider);
      final newLoc = LocationModel(
        id: 'user-loc-${DateTime.now().millisecondsSinceEpoch}',
        name: trimmedName,
        type: type,
        description: description.trim(),
        notes: notes.trim(),
        lat: lat,
        lng: lng,
        deviceId: '',
        online: true,
        lastSeen: DateTime.now(),
      );

      await repo.addLocation(newLoc, isUserAdded: true);
      state = state.copyWith(lastSubmissionTime: DateTime.now());
      await fetchLocations();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<bool> updateLocation(LocationModel location) async {
    final adminKey = ref.read(adminKeyProvider) ?? '';
    try {
      final repo = ref.read(airQualityRepositoryProvider);
      await repo.updateLocation(location, adminKey);
      await fetchLocations();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> deleteLocation(String locationId) async {
    final adminKey = ref.read(adminKeyProvider) ?? '';
    try {
      final repo = ref.read(airQualityRepositoryProvider);
      await repo.deleteLocation(locationId, adminKey);
      await fetchLocations();
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}

final locationsViewModelProvider = StateNotifierProvider<LocationsViewModel, LocationsState>((ref) {
  return LocationsViewModel(ref);
});
