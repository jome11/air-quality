import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:air_quality_monitor/features/overview/presentation/views/overview_view.dart';
import 'package:air_quality_monitor/app/theme.dart';
import 'package:air_quality_monitor/models/air_quality_models.dart';
import 'package:air_quality_monitor/repositories/air_quality_repository.dart';
import 'package:air_quality_monitor/core/providers.dart';

class EmptyReadingMockRepository extends MockAirQualityRepository {
  @override
  Future<ReadingModel> getLatestReading(String locationId) async {
    // Return null-like or throw/delay to simulate no reading yet if desired,
    // or we can test location cards when readings are null by overriding repository or state.
    throw Exception('No reading available');
  }
}

void main() {
  testWidgets('Overview screen renders Merkato, AASTU and metrics in light and dark themes', (WidgetTester tester) async {
    // Test Light Theme
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          airQualityRepositoryProvider.overrideWithValue(MockAirQualityRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(body: OverviewView()),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Merkato'), findsOneWidget);
    expect(find.text('AASTU'), findsOneWidget);
    expect(find.text('Temperature'), findsNWidgets(2));
    expect(find.text('Humidity'), findsNWidgets(2));
    expect(find.text('Gas level (MQ135)'), findsNWidgets(2));
    expect(find.text('Dust particles'), findsNWidgets(2));

    // Test Dark Theme
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          airQualityRepositoryProvider.overrideWithValue(MockAirQualityRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(body: OverviewView()),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Merkato'), findsOneWidget);
    expect(find.text('AASTU'), findsOneWidget);
  });
}
