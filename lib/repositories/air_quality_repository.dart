import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../models/air_quality_models.dart';

abstract class AirQualityRepository {
  Future<List<LocationModel>> getLocations();
  Future<ReadingModel?> getLatestReading(String locationId);
  Future<List<ReadingModel>> getReadings(String locationId, {DateTime? from, DateTime? to, int limit = 500});
  Future<List<AlertModel>> getAlerts(String locationId, {int limit = 50});
  Future<CompareResponseModel> compareLocations({required List<String> locationIds, DateTime? from, DateTime? to, String? bucket});
  Future<List<GeocodeModel>> geocode(String query);
  Future<AnalysisModel> getAnalysis({required List<String> locationIds, required DateTime from, required DateTime to});
  Future<LocationModel> addLocation(LocationModel location, {String? adminKey, bool isUserAdded = true});
  Future<LocationModel> updateLocation(LocationModel location, String adminKey);
  Future<void> deleteLocation(String locationId, String adminKey);
}

class ApiAirQualityRepository implements AirQualityRepository {
  final ApiClient apiClient;

  ApiAirQualityRepository({required this.apiClient});

  String _extractError(dynamic e) {
    if (e is DioException) {
      if (e.error is String) return e.error as String;
      if (e.message != null) return e.message!;
    }
    return e.toString();
  }

  @override
  Future<List<LocationModel>> getLocations() async {
    try {
      final response = await apiClient.dio.get('/api/locations');
      final list = response.data as List;
      return list.map((e) => LocationModel.fromJson(e)).toList();
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  @override
  Future<ReadingModel?> getLatestReading(String locationId) async {
    try {
      final response = await apiClient.dio.get('/api/readings/latest', queryParameters: {'location_id': locationId});
      final data = response.data;
      if (data is! Map) return null;
      final r = data['reading'];
      if (r is! Map) return null; // the location has no readings yet
      return ReadingModel.fromJson({...Map<String, dynamic>.from(r), 'location_id': locationId});
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<ReadingModel>> getReadings(String locationId, {DateTime? from, DateTime? to, int limit = 500}) async {
    final params = <String, dynamic>{
      'location_id': locationId,
      'limit': limit,
    };
    if (from != null) params['from'] = from.toUtc().toIso8601String();
    if (to != null) params['to'] = to.toUtc().toIso8601String();

    try {
      final response = await apiClient.dio.get('/api/readings', queryParameters: params);
      final list = response.data as List;
      return list
          .map((e) => ReadingModel.fromJson({...Map<String, dynamic>.from(e as Map), 'location_id': locationId}))
          .toList();
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  @override
  Future<List<AlertModel>> getAlerts(String locationId, {int limit = 50}) async {
    try {
      final response = await apiClient.dio.get('/api/alerts', queryParameters: {'location_id': locationId, 'limit': limit});
      final list = response.data as List;
      return list.map((e) => AlertModel.fromJson(e)).toList();
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  @override
  Future<CompareResponseModel> compareLocations({required List<String> locationIds, DateTime? from, DateTime? to, String? bucket}) async {
    final start = from ?? DateTime.now().subtract(const Duration(days: 7));
    final end = to ?? DateTime.now();
    final durationDays = end.difference(start).inDays;
    final resolvedBucket = bucket ?? (durationDays <= 7 ? 'hour' : 'day');

    final params = <String, dynamic>{
      'location_ids': locationIds.join(','),
      'bucket': resolvedBucket,
    };
    if (from != null) params['from'] = from.toUtc().toIso8601String();
    if (to != null) params['to'] = to.toUtc().toIso8601String();

    try {
      final response = await apiClient.dio.get('/api/compare', queryParameters: params);
      return CompareResponseModel.fromJson(response.data);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  @override
  Future<List<GeocodeModel>> geocode(String query) async {
    try {
      final response = await apiClient.dio.get('/api/geocode', queryParameters: {'q': query});
      final list = response.data as List;
      return list.map((e) => GeocodeModel.fromJson(e)).toList();
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  @override
  Future<AnalysisModel> getAnalysis({required List<String> locationIds, required DateTime from, required DateTime to}) async {
    try {
      final response = await apiClient.dio.post(
        '/api/analysis',
        data: {
          'location_ids': locationIds,
          'from': from.toUtc().toIso8601String(),
          'to': to.toUtc().toIso8601String(),
        },
        options: Options(receiveTimeout: const Duration(seconds: 40)),
      );
      return AnalysisModel.fromJson(response.data);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  @override
  Future<LocationModel> addLocation(LocationModel location, {String? adminKey, bool isUserAdded = true}) async {
    try {
      final payload = {
        'name': location.name,
        'type': location.type,
        'description': location.description,
        'notes': location.notes,
        'lat': location.lat,
        'lng': location.lng,
        'website': '', // Hidden honeypot field
      };
      final response = await apiClient.dio.post('/api/locations', data: payload);
      return LocationModel.fromJson(response.data is Map && response.data.containsKey('id') ? response.data : location.toJson());
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  @override
  Future<LocationModel> updateLocation(LocationModel location, String adminKey) async {
    try {
      apiClient.setAdminKey(adminKey);
      final response = await apiClient.dio.put('/api/locations/${location.id}', data: location.toJson());
      return LocationModel.fromJson(response.data);
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }

  @override
  Future<void> deleteLocation(String locationId, String adminKey) async {
    try {
      apiClient.setAdminKey(adminKey);
      await apiClient.dio.delete('/api/locations/$locationId');
    } catch (e) {
      throw Exception(_extractError(e));
    }
  }
}

class LocalStorageLocationRepository implements AirQualityRepository {
  static const String _storageKey = 'user_added_locations_v1';
  final MockAirQualityRepository _mockBase = MockAirQualityRepository();

  bool isValidCoordinate(double lat, double lng) {
    return lat >= -90.0 && lat <= 90.0 && lng >= -180.0 && lng <= 180.0;
  }

  bool isWithin50Meters(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusMeters = 6371000.0;
    final dLat = (lat2 - lat1) * (pi / 180.0);
    final dLon = (lon2 - lon1) * (pi / 180.0);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180.0)) * cos(lat2 * (pi / 180.0)) *
            sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final distance = earthRadiusMeters * c;
    return distance <= 50.0;
  }

  Future<List<LocationModel>> _getUserLocations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return [];
      final list = jsonDecode(raw) as List;
      return list.map((e) => LocationModel.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveUserLocations(List<LocationModel> locations) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(locations.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, raw);
  }

  @override
  Future<List<LocationModel>> getLocations() async {
    final seed = await _mockBase.getLocations();
    final user = await _getUserLocations();
    final map = <String, LocationModel>{};
    for (var l in seed) {
      map[l.id] = l;
    }
    for (var l in user) {
      map[l.id] = l;
    }
    return map.values.toList();
  }

  @override
  Future<ReadingModel?> getLatestReading(String locationId) async {
    try {
      return await _mockBase.getLatestReading(locationId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<ReadingModel>> getReadings(String locationId, {DateTime? from, DateTime? to, int limit = 500}) async {
    try {
      return await _mockBase.getReadings(locationId, from: from, to: to, limit: limit);
    } catch (_) {
      return [];
    }
  }

  @override
  Future<List<AlertModel>> getAlerts(String locationId, {int limit = 50}) async {
    try {
      return await _mockBase.getAlerts(locationId, limit: limit);
    } catch (_) {
      return [];
    }
  }

  @override
  Future<CompareResponseModel> compareLocations({required List<String> locationIds, DateTime? from, DateTime? to, String? bucket}) async {
    final validIds = <String>[];
    for (final id in locationIds) {
      final reading = await getLatestReading(id);
      if (reading != null) {
        validIds.add(id);
      }
    }
    if (validIds.isEmpty) {
      validIds.addAll(locationIds);
    }
    return _mockBase.compareLocations(locationIds: validIds, from: from, to: to, bucket: bucket);
  }

  @override
  Future<List<GeocodeModel>> geocode(String query) async {
    return _mockBase.geocode(query);
  }

  @override
  Future<AnalysisModel> getAnalysis({required List<String> locationIds, required DateTime from, required DateTime to}) async {
    return _mockBase.getAnalysis(locationIds: locationIds, from: from, to: to);
  }

  @override
  Future<LocationModel> addLocation(LocationModel location, {String? adminKey, bool isUserAdded = true}) async {
    if (!isValidCoordinate(location.lat, location.lng)) {
      throw Exception('Invalid coordinates.');
    }

    final allLocs = await getLocations();
    for (final existing in allLocs) {
      if (isWithin50Meters(existing.lat, existing.lng, location.lat, location.lng)) {
        throw Exception('A location already exists within 50 meters ("${existing.name}").');
      }
    }

    final userLocs = await _getUserLocations();
    userLocs.add(location);
    await _saveUserLocations(userLocs);
    return location;
  }

  @override
  Future<LocationModel> updateLocation(LocationModel location, String adminKey) async {
    final userLocs = await _getUserLocations();
    final index = userLocs.indexWhere((l) => l.id == location.id);
    if (index != -1) {
      userLocs[index] = location;
      await _saveUserLocations(userLocs);
    } else {
      if (adminKey.isEmpty) {
        throw Exception('Admin key required to edit seed locations.');
      }
      await _mockBase.updateLocation(location, adminKey);
    }
    return location;
  }

  @override
  Future<void> deleteLocation(String locationId, String adminKey) async {
    final userLocs = await _getUserLocations();
    final initialLen = userLocs.length;
    userLocs.removeWhere((l) => l.id == locationId);
    if (userLocs.length < initialLen) {
      await _saveUserLocations(userLocs);
    } else {
      if (adminKey.isEmpty) {
        throw Exception('Admin key required to delete seed locations.');
      }
      await _mockBase.deleteLocation(locationId, adminKey);
    }
  }
}

class MockAirQualityRepository implements AirQualityRepository {
  final Random _random = Random(42);

  final List<LocationModel> _locations = [
    LocationModel(
      id: 'merkato',
      name: 'Merkato',
      type: 'Market / commercial',
      description: 'Bustling open-air market area with high vehicular and pedestrian traffic.',
      notes: 'Heavy diesel traffic and roadside dust.',
      lat: 9.018,
      lng: 38.725,
      deviceId: 'node-01',
      online: true,
      lastSeen: DateTime.now().subtract(const Duration(seconds: 15)),
    ),
    LocationModel(
      id: 'aastu',
      name: 'AASTU',
      type: 'Campus / institutional',
      description: 'University campus with open green spaces and lower traffic density.',
      notes: 'Surrounded by trees and gardens.',
      lat: 8.879,
      lng: 38.758,
      deviceId: 'node-02',
      online: true,
      lastSeen: DateTime.now().subtract(const Duration(seconds: 10)),
    ),
  ];

  AirQualityStatus _getStatusFor(double dust, int gas) {
    if (dust > 450 || gas > 2500) return AirQualityStatus.poor;
    if (dust > 250 || gas > 1500) return AirQualityStatus.moderate;
    return AirQualityStatus.good;
  }

  @override
  Future<List<LocationModel>> getLocations() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List.from(_locations);
  }

  @override
  Future<ReadingModel?> getLatestReading(String locationId) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (locationId != 'merkato' && locationId != 'aastu') {
      return null;
    }
    final now = DateTime.now();
    final hour = now.hour;
    final isMerkato = locationId == 'merkato';

    bool isRushHour = (hour >= 7 && hour <= 9) || (hour >= 17 && hour <= 19);
    double rushMultiplier = isRushHour ? 1.6 : 1.0;

    double baseTemp = 24.0 + (_random.nextDouble() * 6.0);
    double baseHumidity = 45.0 + (_random.nextDouble() * 20.0);

    double dust;
    int gas;

    if (isMerkato) {
      dust = (350.0 + _random.nextDouble() * 250.0) * rushMultiplier;
      gas = ((2200 + _random.nextInt(1200)) * rushMultiplier).toInt();
    } else {
      dust = (120.0 + _random.nextDouble() * 120.0) * (isRushHour ? 1.2 : 1.0);
      gas = ((900 + _random.nextInt(600)) * (isRushHour ? 1.2 : 1.0)).toInt();
    }

    return ReadingModel(
      locationId: locationId,
      timestamp: now,
      temperatureC: double.parse(baseTemp.toStringAsFixed(1)),
      humidityPct: double.parse(baseHumidity.toStringAsFixed(1)),
      gasRaw: gas,
      dustPcs: double.parse(dust.toStringAsFixed(1)),
      status: _getStatusFor(dust, gas),
    );
  }

  @override
  Future<List<ReadingModel>> getReadings(String locationId, {DateTime? from, DateTime? to, int limit = 500}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (locationId != 'merkato' && locationId != 'aastu') return [];
    final endTime = to ?? DateTime.now();
    final startTime = from ?? endTime.subtract(const Duration(hours: 24));
    
    final results = <ReadingModel>[];
    DateTime current = startTime;
    final step = Duration(minutes: max(1, endTime.difference(startTime).inMinutes ~/ limit));

    while (current.isBefore(endTime) && results.length < limit) {
      final hour = current.hour;
      final isMerkato = locationId == 'merkato';
      bool isRushHour = (hour >= 7 && hour <= 9) || (hour >= 17 && hour <= 19);
      double rushMult = isRushHour ? 1.7 : 1.0;

      double temp = 22.0 + sin(current.hour * pi / 12) * 5.0 + _random.nextDouble() * 2.0;
      double hum = 50.0 - sin(current.hour * pi / 12) * 15.0 + _random.nextDouble() * 5.0;
      
      double dust;
      int gas;
      if (isMerkato) {
        dust = (300.0 + _random.nextDouble() * 300.0) * rushMult;
        gas = ((2000 + _random.nextInt(1500)) * rushMult).toInt();
      } else {
        dust = (100.0 + _random.nextDouble() * 150.0) * (isRushHour ? 1.3 : 1.0);
        gas = ((800 + _random.nextInt(700)) * (isRushHour ? 1.3 : 1.0)).toInt();
      }

      results.add(ReadingModel(
        locationId: locationId,
        timestamp: current,
        temperatureC: double.parse(temp.toStringAsFixed(1)),
        humidityPct: double.parse(hum.toStringAsFixed(1)),
        gasRaw: gas,
        dustPcs: double.parse(dust.toStringAsFixed(1)),
        status: _getStatusFor(dust, gas),
      ));

      current = current.add(step);
    }

    return results;
  }

  @override
  Future<List<AlertModel>> getAlerts(String locationId, {int limit = 50}) async {
    await Future.delayed(const Duration(milliseconds: 200));
    if (locationId != 'merkato' && locationId != 'aastu') return [];
    final now = DateTime.now();
    final isMerkato = locationId == 'merkato';
    final count = isMerkato ? 6 : 2;

    final alerts = <AlertModel>[];
    for (int i = 0; i < count && i < limit; i++) {
      final time = now.subtract(Duration(hours: i * 3 + _random.nextInt(2)));
      final kinds = [AlertKind.alert, AlertKind.normal, AlertKind.fault];
      final kind = kinds[i % kinds.length];
      String text = kind == AlertKind.alert
          ? 'Dust particle count high'
          : (kind == AlertKind.normal ? 'Air quality returned to normal' : 'Sensor fault detected on DSM501A');
      alerts.add(AlertModel(ts: time, kind: kind, text: text));
    }
    return alerts;
  }

  @override
  Future<CompareResponseModel> compareLocations({required List<String> locationIds, DateTime? from, DateTime? to, String? bucket}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final endTime = to ?? DateTime.now();
    final startTime = from ?? endTime.subtract(const Duration(days: 7));
    final durationDays = endTime.difference(startTime).inDays;
    final resolvedBucket = bucket ?? (durationDays <= 7 ? 'hour' : 'day');

    List<LocationSeriesModel> locSeriesList = [];

    for (final locId in locationIds) {
      final readings = await getReadings(locId, from: startTime, to: endTime, limit: 168);
      final points = readings.map((r) => SeriesPointModel(
            t: r.timestamp,
            temperatureC: r.temperatureC,
            humidityPct: r.humidityPct,
            gasRaw: r.gasRaw,
            dustPcs: r.dustPcs,
          )).toList();

      if (points.isEmpty) {
        locSeriesList.add(LocationSeriesModel(
          locationId: locId,
          series: [],
          summary: SummaryModel(poorSharePct: 0, sampleCount: 0),
        ));
        continue;
      }

      double tMin = points.map((e) => e.temperatureC ?? 0).reduce(min);
      double tMax = points.map((e) => e.temperatureC ?? 0).reduce(max);
      double tAvg = points.map((e) => e.temperatureC ?? 0).reduce((a, b) => a + b) / points.length;

      double hMin = points.map((e) => e.humidityPct ?? 0).reduce(min);
      double hMax = points.map((e) => e.humidityPct ?? 0).reduce(max);
      double hAvg = points.map((e) => e.humidityPct ?? 0).reduce((a, b) => a + b) / points.length;

      int gMin = points.map((e) => e.gasRaw ?? 0).reduce(min);
      int gMax = points.map((e) => e.gasRaw ?? 0).reduce(max);
      double gAvg = points.map((e) => e.gasRaw ?? 0).reduce((a, b) => a + b) / points.length;

      double dMin = points.map((e) => e.dustPcs ?? 0).reduce(min);
      double dMax = points.map((e) => e.dustPcs ?? 0).reduce(max);
      double dAvg = points.map((e) => e.dustPcs ?? 0).reduce((a, b) => a + b) / points.length;

      int poorCount = readings.where((r) => r.status == AirQualityStatus.poor).length;
      double poorShare = (poorCount / readings.length) * 100;

      locSeriesList.add(LocationSeriesModel(
        locationId: locId,
        series: points,
        summary: SummaryModel(
          temperatureC: MetricSummaryModel(min: tMin, avg: tAvg, max: tMax),
          humidityPct: MetricSummaryModel(min: hMin, avg: hAvg, max: hMax),
          gasRaw: MetricSummaryModel(min: gMin.toDouble(), avg: gAvg, max: gMax.toDouble()),
          dustPcs: MetricSummaryModel(min: dMin, avg: dAvg, max: dMax),
          poorSharePct: double.parse(poorShare.toStringAsFixed(1)),
          sampleCount: readings.length,
        ),
      ));
    }

    return CompareResponseModel(
      from: startTime,
      to: endTime,
      locations: locSeriesList,
    );
  }

  @override
  Future<List<GeocodeModel>> geocode(String query) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return [
      GeocodeModel(displayName: '$query, Addis Ababa, Ethiopia', lat: 9.02, lng: 38.74),
      GeocodeModel(displayName: '$query Central Station, Addis Ababa', lat: 9.00, lng: 38.76),
    ];
  }

  @override
  Future<AnalysisModel> getAnalysis({required List<String> locationIds, required DateTime from, required DateTime to}) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final primaryLoc = locationIds.isNotEmpty ? locationIds[0] : 'merkato';
    final secondaryLoc = locationIds.length > 1 ? locationIds[1] : 'aastu';

    return AnalysisModel(
      report: ReportModel(
        overview: 'Dust is about 2.4 times higher in ${primaryLoc.toUpperCase()} than in ${secondaryLoc.toUpperCase()} over the selected period. Overall conditions show distinct diurnal patterns.',
        metrics: [
          ReportMetricModel(metric: 'temperature', text: 'Temperature averaged 25.4 °C at $primaryLoc and 22.1 °C at $secondaryLoc, representing a 14.9% variance.'),
          ReportMetricModel(metric: 'humidity', text: 'Humidity was 48.0% at $primaryLoc and 55.2% at $secondaryLoc.'),
          ReportMetricModel(metric: 'gas', text: 'Gas levels averaged 2400 ADC at $primaryLoc versus 1100 ADC at $secondaryLoc.'),
          ReportMetricModel(metric: 'dust', text: 'Dust particle counts averaged 420 pcs at $primaryLoc compared to 175 pcs at $secondaryLoc.'),
        ],
        explanations: locationIds.map((id) => FactorModel(
              locationId: id,
              text: 'At $id, elevated readings may be related to local traffic density, roadside dust, and surrounding commercial activity.',
            )).toList(),
        limitations: 'Sensor values are relative and uncalibrated. Sample count: 2880 samples over the selected range.',
        conclusion: '$primaryLoc experiences higher particulate and gas loading during peak hours compared to $secondaryLoc.',
      ),
      summary: 'Mock report analysis for ${locationIds.join(', ')}.',
      keyPoints: [
        'Particulate matter peaks during rush hours.',
        'Gas sensor readings remain elevated in commercial zones.',
      ],
      likelyFactors: locationIds.map((id) => FactorModel(
            locationId: id,
            text: 'At $id, readings may be related to local traffic density.',
          )).toList(),
      dataUsed: {
        'sample_count': {for (var id in locationIds) id: 2880},
        'from': from.toUtc().toIso8601String(),
        'to': to.toUtc().toIso8601String(),
      },
      generatedAt: DateTime.now(),
      disclaimer: 'AI-generated interpretation of the measured data and the location notes. Contributing factors are possible explanations, not confirmed causes. Sensor values are relative and uncalibrated.',
    );
  }

  @override
  Future<LocationModel> addLocation(LocationModel location, {String? adminKey, bool isUserAdded = true}) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _locations.add(location);
    return location;
  }

  @override
  Future<LocationModel> updateLocation(LocationModel location, String adminKey) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _locations.indexWhere((l) => l.id == location.id);
    if (index != -1) {
      _locations[index] = location;
    }
    return location;
  }

  @override
  Future<void> deleteLocation(String locationId, String adminKey) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _locations.removeWhere((l) => l.id == locationId);
  }
}
