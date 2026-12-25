import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../core/csv_downloader.dart';
import '../../../../core/providers.dart';
import '../../../../models/air_quality_models.dart';
import '../viewmodels/history_viewmodel.dart';

class HistoryView extends ConsumerStatefulWidget {
  const HistoryView({super.key});

  @override
  ConsumerState<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<HistoryView> {
  int _rowsPerPage = 10;
  int _currentPage = 0;

  void _downloadCsv(List readings, String locationId, String timeRange) {
    if (readings.isEmpty) return;
    final buffer = StringBuffer();
    buffer.writeln('LocationId,Timestamp,Temperature_C,Humidity_Pct,Gas_Raw,Dust_Pcs,Status');
    for (final r in readings) {
      buffer.writeln('${r.locationId},${r.timestamp.toIso8601String()},${r.temperatureC ?? ''},${r.humidityPct ?? ''},${r.gasRaw ?? ''},${r.dustPcs ?? ''},${r.status.name}');
    }
    downloadCsvFile('air_quality_${locationId}_$timeRange.csv', buffer.toString());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(historyViewModelProvider);
    final textColor = Theme.of(context).colorScheme.onSurface;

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
                  'Air quality: Detailed history & analytics',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: textColor),
                ),
                OutlinedButton.icon(
                  onPressed: state.readings.isNotEmpty ? () => _downloadCsv(state.readings, state.locationId, state.timeRange) : null,
                  icon: const Icon(Icons.download, size: 16),
                  label: const Text('Download CSV'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Location selector and Time range chips
            Row(
              children: [
                FutureBuilder(
                  future: ref.read(airQualityRepositoryProvider).getLocations(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const CircularProgressIndicator(strokeWidth: 2);
                    final locations = snapshot.data!;
                    return FutureBuilder(
                      future: Future.wait(locations.map((l) => ref.read(airQualityRepositoryProvider).getLatestReading(l.id))),
                      builder: (context, readingSnapshot) {
                        final readingsList = readingSnapshot.data ?? [];
                        return DropdownButton<String>(
                          value: state.locationId,
                          items: locations.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final loc = entry.value;
                            final hasReading = idx < readingsList.length && readingsList[idx] != null;
                            return DropdownMenuItem<String>(
                              value: loc.id,
                              enabled: hasReading,
                              child: Text(hasReading ? loc.name : '${loc.name} (No readings yet)'),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              ref.read(historyViewModelProvider.notifier).setLocation(val);
                            }
                          },
                        );
                      },
                    );
                  },
                ),
                const SizedBox(width: 24),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('1 Hour'),
                      selected: state.timeRange == '1h',
                      onSelected: (val) {
                        if (val) ref.read(historyViewModelProvider.notifier).setTimeRange('1h');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('24 Hours'),
                      selected: state.timeRange == '24h',
                      onSelected: (val) {
                        if (val) ref.read(historyViewModelProvider.notifier).setTimeRange('24h');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('7 Days'),
                      selected: state.timeRange == '7d',
                      onSelected: (val) {
                        if (val) ref.read(historyViewModelProvider.notifier).setTimeRange('7d');
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (state.isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(strokeWidth: 2)))
            else if (state.error != null)
              Center(child: Text('Error: ${state.error}'))
            else if (state.readings.isEmpty)
              const Center(child: Text('No readings found for this location.'))
            else ...[
              // Summary Row
              _buildSummaryRow(),
              const SizedBox(height: 24),

              // Charts
              _buildChartCard('Dust particles (pcs/0.01cf)', (r) => r.dustPcs ?? 0, Colors.brown, state),
              const SizedBox(height: 24),
              _buildChartCard('Gas level (raw ADC)', (r) => (r.gasRaw ?? 0).toDouble(), Colors.purple, state),
              const SizedBox(height: 24),
              _buildChartCard('Temperature (°C)', (r) => r.temperatureC ?? 0, Colors.orange, state),
              const SizedBox(height: 24),
              _buildChartCard('Humidity (%)', (r) => r.humidityPct ?? 0, Colors.blue, state),
              const SizedBox(height: 24),

              // Paginated Table View
              _buildTableCard(state),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow() {
    if (_stateReadingsEmpty) return const SizedBox();
    double avgTemp = stateReadings.map((e) => e.temperatureC ?? 0).reduce((a, b) => a + b) / stateReadings.length;
    double avgHum = stateReadings.map((e) => e.humidityPct ?? 0).reduce((a, b) => a + b) / stateReadings.length;
    double avgGas = stateReadings.map((e) => (e.gasRaw ?? 0).toDouble()).reduce((a, b) => a + b) / stateReadings.length;
    double avgDust = stateReadings.map((e) => e.dustPcs ?? 0).reduce((a, b) => a + b) / stateReadings.length;

    return Row(
      children: [
        Expanded(child: _summaryCard('Avg Temp', '${avgTemp.toStringAsFixed(1)} °C', Colors.orange)),
        const SizedBox(width: 12),
        Expanded(child: _summaryCard('Avg Humidity', '${avgHum.toStringAsFixed(1)} %', Colors.blue)),
        const SizedBox(width: 12),
        Expanded(child: _summaryCard('Avg Gas', '${avgGas.toStringAsFixed(0)} ADC', Colors.purple)),
        const SizedBox(width: 12),
        Expanded(child: _summaryCard('Avg Dust', '${avgDust.toStringAsFixed(1)} pcs', Colors.brown)),
      ],
    );
  }

  bool get _stateReadingsEmpty => ref.watch(historyViewModelProvider).readings.isEmpty;
  List<dynamic> get stateReadings => ref.watch(historyViewModelProvider).readings;

  Widget _summaryCard(String title, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard(String title, double Function(dynamic) selector, Color color, HistoryState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            SizedBox(
              height: 220,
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
                          if (value.toInt() < 0 || value.toInt() >= state.readings.length) return const Text('');
                          final date = state.readings[value.toInt()].timestamp;
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              state.timeRange == '1h' ? DateFormat('HH:mm:ss').format(date) : DateFormat('HH:mm').format(date),
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.withOpacity(0.3))),
                  lineBarsData: [
                    LineChartBarData(
                      spots: state.readings.asMap().entries.map((e) => FlSpot(e.key.toDouble(), selector(e.value))).toList(),
                      isCurved: false,
                      color: color,
                      barWidth: 2,
                      dotData: FlDotData(show: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableCard(HistoryState state) {
    final totalPages = (state.readings.length / _rowsPerPage).ceil();
    final startIndex = _currentPage * _rowsPerPage;
    final endIndex = (startIndex + _rowsPerPage < state.readings.length) ? startIndex + _rowsPerPage : state.readings.length;
    final pageReadings = state.readings.sublist(startIndex, endIndex);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Readings table', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    const Text('Rows per page:'),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: _rowsPerPage,
                      items: [10, 25, 50].map((v) => DropdownMenuItem(value: v, child: Text('$v'))).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() { _rowsPerPage = val; _currentPage = 0; });
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Timestamp')),
                  DataColumn(label: Text('Temperature (°C)')),
                  DataColumn(label: Text('Humidity (%)')),
                  DataColumn(label: Text('Gas (ADC)')),
                  DataColumn(label: Text('Dust (pcs)')),
                  DataColumn(label: Text('Status')),
                ],
                rows: pageReadings.map((r) => DataRow(cells: [
                  DataCell(Text(DateFormat('yyyy-MM-dd HH:mm:ss').format(r.timestamp))),
                  DataCell(Text(r.temperatureC?.toStringAsFixed(1) ?? '-')),
                  DataCell(Text(r.humidityPct?.toStringAsFixed(1) ?? '-')),
                  DataCell(Text('${r.gasRaw ?? '-'}')),
                  DataCell(Text(r.dustPcs?.toStringAsFixed(1) ?? '-')),
                  DataCell(Text(r.status.name.toUpperCase())),
                ])).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Page ${_currentPage + 1} of ${totalPages == 0 ? 1 : totalPages}'),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _currentPage > 0 ? () => setState(() => _currentPage--) : null,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _currentPage < totalPages - 1 ? () => setState(() => _currentPage++) : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
