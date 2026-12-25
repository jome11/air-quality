import 'package:flutter_test/flutter_test.dart';
import 'package:air_quality_monitor/models/air_quality_models.dart';

void main() {
  group('Updated Air Quality Models Tests', () {
    test('LocationModel fromJson & toJson with type and notes', () {
      final json = {
        'id': 'merkato',
        'name': 'Merkato',
        'type': 'Market / commercial',
        'description': 'Open air market',
        'notes': 'Heavy traffic',
        'lat': 9.018,
        'lng': 38.725,
        'device_id': 'node-01',
        'online': true,
        'last_seen': '2026-12-13T10:00:00.000Z',
      };

      final loc = LocationModel.fromJson(json);
      expect(loc.id, 'merkato');
      expect(loc.type, 'Market / commercial');
      expect(loc.notes, 'Heavy traffic');

      final backToJson = loc.toJson();
      expect(backToJson['type'], 'Market / commercial');
    });

    test('AnalysisModel fromJson', () {
      final json = {
        'summary': 'Test summary',
        'key_points': ['Point 1'],
        'likely_factors': [{'location_id': 'merkato', 'text': 'Traffic factor'}],
        'data_used': {'sample_count': 100},
        'generated_at': '2026-12-13T10:00:00.000Z',
        'disclaimer': 'Test disclaimer',
      };

      final analysis = AnalysisModel.fromJson(json);
      expect(analysis.summary, 'Test summary');
      expect(analysis.keyPoints.length, 1);
      expect(analysis.likelyFactors[0].locationId, 'merkato');
    });
  });
}
