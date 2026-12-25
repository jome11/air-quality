import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:air_quality_monitor/models/air_quality_models.dart';
import 'package:air_quality_monitor/core/api_client.dart';

void main() {
  group('Update 4 Unit & Integration Tests', () {
    test('ReadingModel parses null metrics safely', () {
      final json = {
        'location_id': 'loc-01',
        'timestamp': '2026-12-16T12:00:00Z',
        'temperature_c': null,
        'humidity_pct': 50.0,
        'gas_raw': null,
        'dust_pcs': null,
        'status': 'good',
      };
      final reading = ReadingModel.fromJson(json);
      expect(reading.locationId, 'loc-01');
      expect(reading.temperatureC, isNull);
      expect(reading.humidityPct, 50.0);
      expect(reading.gasRaw, isNull);
      expect(reading.dustPcs, isNull);
      expect(reading.status, AirQualityStatus.good);
    });

    test('AlertModel parses alert kinds a, o, f', () {
      final jsonA = {'ts': '2026-12-16T12:00:00Z', 'kind': 'a', 'text': 'Dust high'};
      final jsonO = {'ts': '2026-12-16T12:00:00Z', 'kind': 'o', 'text': 'Normal'};
      final jsonF = {'ts': '2026-12-16T12:00:00Z', 'kind': 'f', 'text': 'Fault'};

      expect(AlertModel.fromJson(jsonA).kind, AlertKind.alert);
      expect(AlertModel.fromJson(jsonO).kind, AlertKind.normal);
      expect(AlertModel.fromJson(jsonF).kind, AlertKind.fault);
    });

    test('ApiClient extracts detail error shape { "detail": string }', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000'));
      dio.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) {
          return handler.reject(
            DioException(
              requestOptions: options,
              response: Response(
                requestOptions: options,
                statusCode: 409,
                data: {'detail': 'A location already exists within 50 meters.'},
              ),
              type: DioExceptionType.badResponse,
            ),
          );
        },
      ));

      final client = ApiClient(dioClient: dio);
      expect(
        () async => await client.dio.get('/test'),
        throwsA(isA<DioException>().having((e) => e.error, 'error', 'A location already exists within 50 meters.')),
      );
    });
  });
}
