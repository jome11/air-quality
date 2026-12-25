import 'package:flutter_test/flutter_test.dart';
import 'package:air_quality_monitor/repositories/air_quality_repository.dart';

void main() {
  test('Combined Unit Tests for Models and Repository', () async {
    final repo = LocalStorageLocationRepository();
    final locations = await repo.getLocations();
    expect(locations.length, greaterThanOrEqualTo(2));

    final reading = await repo.getLatestReading('merkato');
    expect(reading, isNotNull);
    expect(reading!.locationId, 'merkato');

    final compare = await repo.compareLocations(locationIds: ['merkato', 'aastu']);
    expect(compare.locations.length, 2);
  });
}
