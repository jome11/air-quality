import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../app/theme.dart';
import '../../../../core/csv_downloader.dart';
import '../../../../core/providers.dart';
import '../../../../models/air_quality_models.dart';
import '../viewmodels/compare_viewmodel.dart';

class CompareView extends ConsumerWidget {
  const CompareView({super.key});

  void _downloadCsv(CompareResponseModel? data, String timeRange) {
    if (data == null) return;
    final buffer = StringBuffer();
    buffer.writeln('Location,Timestamp,Temperature_C,Humidity_Pct,Gas_Raw,Dust_Pcs');

    for (final locSeries in data.locations) {
      for (final pt in locSeries.series) {
        buffer.writeln('${locSeries.locationId},${pt.t.toIso8601String()},${pt.temperatureC ?? ''},${pt.humidityPct ?? ''},${pt.gasRaw ?? ''},${pt.dustPcs ?? ''}');
      }
    }

    downloadCsvFile('air_quality_compare_$timeRange.csv', buffer.toString());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(compareViewModelProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final seriesColors = isDark ? AppColors.chartSeriesDark : AppColors.chartSeriesLight;
    final textColor = Theme.of(context).colorScheme.onSurface;

    // Check if range is >= 7 days for time-of-day chart
    final showTimeOfDay = state.timeRange == '7d' || state.timeRange == '30d';

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header & CSV download
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Air quality: Multi-location comparison',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: textColor),
                ),
                OutlinedButton.icon(
                  onPressed: state.compareData != null ? () => _downloadCsv(state.compareData, state.timeRange) : null,
                  icon: const Icon(Icons.download, size: 16),
                  label: const Text('Download CSV'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Time range selector chips
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('24 Hours'),
                  selected: state.timeRange == '24h',
                  onSelected: (val) {
                    if (val) ref.read(compareViewModelProvider.notifier).setTimeRange('24h');
                  },
                ),
                ChoiceChip(
                  label: const Text('7 Days'),
                  selected: state.timeRange == '7d',
                  onSelected: (val) {
                    if (val) ref.read(compareViewModelProvider.notifier).setTimeRange('7d');
                  },
                ),
                ChoiceChip(
                  label: const Text('30 Days'),
                  selected: state.timeRange == '30d',
                  onSelected: (val) {
                    if (val) ref.read(compareViewModelProvider.notifier).setTimeRange('30d');
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (state.isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(strokeWidth: 2)))
            else if (state.error != null)
              Center(child: Text('Error: ${state.error}'))
            else if (state.compareData == null || state.compareData!.locations.isEmpty)
              const Center(child: Text('No comparison data available.'))
            else ...[
              // Summary Table Card with sample_count and poor_share_pct
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Summary statistics', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Location')),
                            DataColumn(label: Text('Metric')),
                            DataColumn(label: Text('Min')),
                            DataColumn(label: Text('Average')),
                            DataColumn(label: Text('Max')),
                            DataColumn(label: Text('Poor Share %')),
                            DataColumn(label: Text('Samples')),
                          ],
                          rows: state.compareData!.locations.expand((loc) {
                            final s = loc.summary;
                            return [
                              DataRow(cells: [
                                DataCell(Text(loc.locationId.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w600))),
                                const DataCell(Text('Dust (pcs/0.01cf)')),
                                DataCell(Text(s.dustPcs?.min?.toStringAsFixed(1) ?? '-')),
                                DataCell(Text(s.dustPcs?.avg?.toStringAsFixed(1) ?? '-')),
                                DataCell(Text(s.dustPcs?.max?.toStringAsFixed(1) ?? '-')),
                                DataCell(Text('${s.poorSharePct}%')),
                                DataCell(Text('${s.sampleCount}')),
                              ]),
                              DataRow(cells: [
                                DataCell(Text('')),
                                const DataCell(Text('Gas (raw ADC)')),
                                DataCell(Text(s.gasRaw?.min?.toStringAsFixed(0) ?? '-')),
                                DataCell(Text(s.gasRaw?.avg?.toStringAsFixed(0) ?? '-')),
                                DataCell(Text(s.gasRaw?.max?.toStringAsFixed(0) ?? '-')),
                                const DataCell(Text('-')),
                                const DataCell(Text('')),
                              ]),
                              DataRow(cells: [
                                DataCell(Text('')),
                                const DataCell(Text('Temperature (°C)')),
                                DataCell(Text(s.temperatureC?.min?.toStringAsFixed(1) ?? '-')),
                                DataCell(Text(s.temperatureC?.avg?.toStringAsFixed(1) ?? '-')),
                                DataCell(Text(s.temperatureC?.max?.toStringAsFixed(1) ?? '-')),
                                const DataCell(Text('-')),
                                const DataCell(Text('')),
                              ]),
                            ];
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Charts
              _buildChartSection(context, 'Dust particles (pcs/0.01cf)', (pt) => pt.dustPcs ?? 0, state.compareData!, seriesColors),
              const SizedBox(height: 24),
              _buildChartSection(context, 'Gas level (raw ADC)', (pt) => (pt.gasRaw ?? 0).toDouble(), state.compareData!, seriesColors),
              const SizedBox(height: 24),
              _buildChartSection(context, 'Temperature (°C)', (pt) => pt.temperatureC ?? 0, state.compareData!, seriesColors),
              const SizedBox(height: 24),
              _buildChartSection(context, 'Humidity (%)', (pt) => pt.humidityPct ?? 0, state.compareData!, seriesColors),
              const SizedBox(height: 24),

              // Time-of-day chart (only for 7d or 30d)
              if (showTimeOfDay) ...[
                _buildTimeOfDayChartSection(context, 'Average Dust by Hour of Day (Rush Hour Patterns)', (pt) => pt.dustPcs ?? 0, state.compareData!, seriesColors),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChartSection(
      BuildContext context, String title, double Function(SeriesPointModel) selector, CompareResponseModel data, List<Color> colors) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                // Legend
                Row(
                  children: data.locations.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final loc = entry.value;
                    final color = colors[idx % colors.length];
                    return Padding(
                      padding: const EdgeInsets.only(left: 12.0),
                      child: Row(
                        children: [
                          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Text(loc.locationId.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 260,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          if (data.locations.isEmpty || value.toInt() < 0) return const Text('');
                          final series = data.locations[0].series;
                          if (value.toInt() >= series.length) return const Text('');
                          final date = series[value.toInt()].t;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              formatAddisAbabaTime(date, pattern: 'MM-dd HH:mm'),
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.withOpacity(0.3))),
                  lineBarsData: data.locations.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final loc = entry.value;
                    final color = colors[idx % colors.length];
                    return LineChartBarData(
                      spots: loc.series.asMap().entries.map((e) => FlSpot(e.key.toDouble(), selector(e.value))).toList(),
                      isCurved: false,
                      color: color,
                      barWidth: 2,
                      dotData: FlDotData(show: false),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeOfDayChartSection(
      BuildContext context, String title, double Function(SeriesPointModel) selector, CompareResponseModel data, List<Color> colors) {
    // Group series points by local hour (0-23)
    final hourlyMap = <String, Map<int, List<double>>>{};
    for (final loc in data.locations) {
      final hourSums = <int, List<double>>{};
      for (int i = 0; i < 24; i++) {
        hourSums[i] = [];
      }
      for (final pt in loc.series) {
        final localHour = pt.t.toUtc().add(const Duration(hours: 3)).hour;
        hourSums[localHour]!.add(selector(pt));
      }
      hourlyMap[loc.locationId] = hourSums;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            SizedBox(
              height: 260,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final hour = value.toInt();
                          if (hour < 0 || hour > 23) return const Text('');
                          return Text('$hour:00', style: const TextStyle(fontSize: 10, color: Colors.grey));
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.withOpacity(0.3))),
                  lineBarsData: data.locations.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final loc = entry.value;
                    final color = colors[idx % colors.length];
                    final hourSums = hourlyMap[loc.locationId]!;
                    final spots = <FlSpot>[];
                    for (int h = 0; h < 24; h++) {
                      final vals = hourSums[h]!;
                      double avg = vals.isNotEmpty ? vals.reduce((a, b) => a + b) / vals.length : 0.0;
                      spots.add(FlSpot(h.toDouble(), avg));
                    }
                    return LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: color,
                      barWidth: 2,
                      dotData: FlDotData(show: false),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
