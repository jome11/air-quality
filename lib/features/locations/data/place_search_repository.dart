import 'package:dio/dio.dart';
import '../../../models/air_quality_models.dart';

abstract class PlaceSearchRepository {
  Future<List<GeocodeModel>> search(String query, {bool searchWorldwide = false});
}

class NominatimBrowserRepository implements PlaceSearchRepository {
  final Dio _dio;
  final Map<String, List<GeocodeModel>> _cache = {};
  DateTime _lastRequestTime = DateTime.fromMillisecondsSinceEpoch(0);

  NominatimBrowserRepository({Dio? dio}) : _dio = dio ?? Dio();

  @override
  Future<List<GeocodeModel>> search(String query, {bool searchWorldwide = false}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final cacheKey = '$trimmed-$searchWorldwide';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    // Rate limiting: enforce at least 1.5 seconds between requests
    final now = DateTime.now();
    final elapsed = now.difference(_lastRequestTime).inMilliseconds;
    if (elapsed < 1500) {
      await Future.delayed(Duration(milliseconds: 1500 - elapsed));
    }
    _lastRequestTime = DateTime.now();

    final queryParams = <String, dynamic>{
      'format': 'jsonv2',
      'q': trimmed,
      'limit': 8,
      'addressdetails': 1,
      'accept-language': 'en',
    };

    if (!searchWorldwide) {
      queryParams['countrycodes'] = 'et';
    }

    try {
      final response = await _dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: queryParams,
      );

      if (response.statusCode == 429) {
        throw Exception('Rate limit exceeded (HTTP 429). Please wait a moment before searching again.');
      }

      final list = response.data as List;
      final results = list.map((e) => GeocodeModel.fromJson(e)).toList();
      _cache[cacheKey] = results;
      return results;
    } on DioException catch (e) {
      if (e.response?.statusCode == 429) {
        throw Exception('Rate limit exceeded (HTTP 429). Please wait a moment before searching again.');
      }
      throw Exception('Network error during place search: ${e.message}');
    }
  }
}

class ApiGeocodeRepository implements PlaceSearchRepository {
  final Dio dio;
  final String baseUrl;

  ApiGeocodeRepository({required this.dio, required this.baseUrl});

  @override
  Future<List<GeocodeModel>> search(String query, {bool searchWorldwide = false}) async {
    final response = await dio.get('$baseUrl/api/geocode', queryParameters: {'q': query});
    final list = response.data as List;
    return list.map((e) => GeocodeModel.fromJson(e)).toList();
  }
}
