import 'package:flutter_test/flutter_test.dart';
import 'package:air_quality_monitor/repositories/air_quality_repository.dart';

void main() {
  group('MockAirQualityRepository Tests', () {
    late LocalStorageLocationRepository repo;

    setUp(() {
      repo = LocalStorageLocationRepository();
    });

    test('getLocations returns Merkato and AASTU', () async {
      final locs = await repo.getLocations();
      expect(locs.length, greaterThanOrEqualTo(2));
      expect(locs.any((l) => l.id == 'merkato'), true);
      expect(locs.any((l) => l.id == 'aastu'), true);
    });

    test('getLatestReading returns valid reading for location', () async {
      final reading = await repo.getLatestReading('merkato');
      expect(reading, isNotNull);
      expect(reading!.locationId, 'merkato');
      expect(reading.temperatureC, greaterThan(0));
      expect(reading.gasRaw, greaterThan(0));
    });

    test('compareLocations returns valid comparison structure', () async {
      final compare = await repo.compareLocations(locationIds: ['merkato', 'aastu']);
      expect(compare.locations.length, 2);
      expect(compare.locations[0].series.isNotEmpty, true);
      expect(compare.locations[0].summary.sampleCount, greaterThan(0));
    });
  });
}
