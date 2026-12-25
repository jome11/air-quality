import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../app/theme.dart';
import '../../../../core/csv_downloader.dart';
import '../../../../core/providers.dart';
import '../../../../models/air_quality_models.dart';
import '../../../history/presentation/viewmodels/history_viewmodel.dart';
import '../viewmodels/overview_viewmodel.dart';

class OverviewView extends ConsumerStatefulWidget {
  const OverviewView({super.key});

  @override
  ConsumerState<OverviewView> createState() => _OverviewViewState();
}

class _OverviewViewState extends ConsumerState<OverviewView> {
  String _reportTimeRange = '24h';
  bool _isGeneratingReport = false;
  AnalysisModel? _inlineReport;
  String? _reportError;

  Color _getStatusColor(AirQualityStatus? status, BuildContext context) {
    if (status == null) return AppColors.offline;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (status) {
      case AirQualityStatus.good:
        return isDark ? AppColors.goodDark : AppColors.goodLight;
      case AirQualityStatus.moderate:
        return isDark ? AppColors.moderateDark : AppColors.moderateLight;
      case AirQualityStatus.poor:
        return isDark ? AppColors.poorDark : AppColors.poorLight;
    }
  }

  String _getStatusText(AirQualityStatus? status) {
    if (status == null) return 'No readings yet';
    switch (status) {
      case AirQualityStatus.good:
        return 'Good';
      case AirQualityStatus.moderate:
        return 'Moderate';
      case AirQualityStatus.poor:
        return 'Poor';
    }
  }

  Future<void> _generateReport(List<String> locationIds) async {
    setState(() {
      _isGeneratingReport = true;
      _reportError = null;
    });
    try {
      final repo = ref.read(airQualityRepositoryProvider);
      final now = DateTime.now();
      DateTime from;
      if (_reportTimeRange == '1h') {
        from = now.subtract(const Duration(hours: 1));
      } else if (_reportTimeRange == '24h') {
        from = now.subtract(const Duration(hours: 24));
      } else if (_reportTimeRange == '7d') {
        from = now.subtract(const Duration(days: 7));
      } else {
        from = now.subtract(const Duration(days: 30));
      }

      final analysis = await repo.getAnalysis(locationIds: locationIds, from: from, to: now);
      if (mounted) {
        setState(() {
          _inlineReport = analysis;
          _isGeneratingReport = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _reportError = e.toString();
          _isGeneratingReport = false;
        });
      }
    }
  }

  void _downloadReportTxt(AnalysisModel analysis) {
    final buffer = StringBuffer();
    buffer.writeln('COMPARISON REPORT');
    buffer.writeln('Generated at: ${formatAddisAbabaTime(analysis.generatedAt)}');
    buffer.writeln('--------------------------------------------------\n');
    if (analysis.report != null) {
      buffer.writeln('OVERVIEW:\n${analysis.report!.overview}\n');
      buffer.writeln('COMPARISON BY METRIC:');
      for (var m in analysis.report!.metrics) {
        buffer.writeln('- ${m.metric.toUpperCase()}: ${m.text}');
      }
      buffer.writeln('\nPOSSIBLE EXPLANATIONS:');
      for (var f in analysis.report!.explanations) {
        buffer.writeln('- [${f.locationId.toUpperCase()}] ${f.text}');
      }
      buffer.writeln('\nLIMITATIONS:\n${analysis.report!.limitations}\n');
      buffer.writeln('CONCLUSION:\n${analysis.report!.conclusion}\n');
    } else {
      buffer.writeln(analysis.summary);
    }
    buffer.writeln('--------------------------------------------------');
    buffer.writeln(analysis.disclaimer);

    downloadCsvFile('comparison_report.txt', buffer.toString());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(overviewViewModelProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).colorScheme.onSurface;

    final tempColor = isDark ? AppColors.tempDark : AppColors.tempLight;
    final humidityColor = isDark ? AppColors.humidityDark : AppColors.humidityLight;
    final gasColor = isDark ? AppColors.gasDark : AppColors.gasLight;
    final dustColor = isDark ? AppColors.dustDark : AppColors.dustLight;

    return RefreshIndicator(
      onRefresh: () => ref.read(overviewViewModelProvider.notifier).fetchData(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title & Timestamp
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Air quality: Locations overview',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: textColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Last updated ${formatAddisAbabaTime(state.lastUpdated, pattern: 'HH:mm:ss')} (UTC+3) · Auto-refreshing every 30s',
                        style: TextStyle(
                          color: textColor.withOpacity(0.6),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => ref.read(overviewViewModelProvider.notifier).fetchData(),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Refresh'),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Error State Banner inside Overview if any
            if (state.error != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Error loading data: ${state.error}', style: TextStyle(color: textColor))),
                      OutlinedButton(
                        onPressed: () => ref.read(overviewViewModelProvider.notifier).fetchData(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Comparison Report Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Comparison report', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                    const SizedBox(height: 8),
                    Text(
                      'Generate a detailed prose comparison report for all monitored locations based on measured data and surroundings.',
                      style: TextStyle(fontSize: 13, color: textColor.withOpacity(0.7)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        DropdownButton<String>(
                          value: _reportTimeRange,
                          items: const [
                            DropdownMenuItem(value: '1h', child: Text('Last hour')),
                            DropdownMenuItem(value: '24h', child: Text('24 hours')),
                            DropdownMenuItem(value: '7d', child: Text('7 days')),
                            DropdownMenuItem(value: '30d', child: Text('30 days')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => _reportTimeRange = val);
                          },
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: _isGeneratingReport || state.locations.isEmpty ? null : () => _generateReport(state.locations.map((l) => l.id).toList()),
                          child: const Text('Generate written report'),
                        ),
                      ],
                    ),
                    if (_isGeneratingReport) ...[
                      const SizedBox(height: 20),
                      const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    ],
                    if (_reportError != null) ...[
                      const SizedBox(height: 16),
                      Text('Error: $_reportError', style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 8),
                      OutlinedButton(onPressed: () => _generateReport(state.locations.map((l) => l.id).toList()), child: const Text('Retry')),
                    ],
                    if (_inlineReport != null && !_isGeneratingReport) ...[
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Generated Written Report', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: textColor)),
                          Text('Generated at ${formatAddisAbabaTime(_inlineReport!.generatedAt)} (UTC+3)', style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.6))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_inlineReport!.report != null) ...[
                        Text(_inlineReport!.report!.overview, style: TextStyle(fontSize: 14, height: 1.5, color: textColor)),
                        const SizedBox(height: 12),
                        Text('Metrics comparison:', style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
                        ..._inlineReport!.report!.metrics.map((m) => Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text('• ${m.text}', style: TextStyle(fontSize: 13, height: 1.4, color: textColor)),
                            )),
                        const SizedBox(height: 12),
                        Text('Possible explanations:', style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
                        ..._inlineReport!.report!.explanations.map((f) => Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text('• [${f.locationId.toUpperCase()}] ${f.text}', style: TextStyle(fontSize: 13, height: 1.4, color: textColor)),
                            )),
                        const SizedBox(height: 12),
                        Text('Limitations: ${_inlineReport!.report!.limitations}', style: TextStyle(fontSize: 13, color: textColor.withOpacity(0.7))),
                        const SizedBox(height: 8),
                        Text('Conclusion: ${_inlineReport!.report!.conclusion}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.4, color: textColor)),
                      ] else ...[
                        Text(_inlineReport!.summary, style: TextStyle(fontSize: 14, height: 1.5, color: textColor)),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              final txt = _inlineReport!.report != null ? _inlineReport!.report!.overview : _inlineReport!.summary;
                              Clipboard.setData(ClipboardData(text: txt));
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report copied to clipboard.')));
                            },
                            icon: const Icon(Icons.copy, size: 14),
                            label: const Text('Copy text'),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            onPressed: () => _downloadReportTxt(_inlineReport!),
                            icon: const Icon(Icons.download, size: 14),
                            label: const Text('Download .txt'),
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () => context.go('/analysis'),
                            child: const Text('Open in Analysis'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Location Cards List - Never render empty, always show name, coordinates, status, and 4 metric tiles
            if (state.isLoading && state.locations.isEmpty)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(strokeWidth: 2)))
            else if (state.locations.isEmpty)
              const Center(child: Text('No locations available.'))
            else
              Column(
                children: state.locations.map((loc) {
                  final reading = state.readings[loc.id];
                  final isOnline = loc.online;
                  final statusColor = isOnline ? _getStatusColor(reading?.status, context) : AppColors.offline;
                  final hasReadings = reading != null;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 20.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color,
                          border: Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.grey),
                        ),
                        child: Row(
                          children: [
                            Container(width: 3.5, color: statusColor),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(20.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Header: Location name only
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          loc.name,
                                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: textColor),
                                        ),
                                        if (!isOnline)
                                          Text('Offline', style: TextStyle(color: AppColors.offline, fontSize: 12, fontWeight: FontWeight.w500))
                                        else if (!hasReadings)
                                          Text('No readings yet', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12, fontWeight: FontWeight.w500)),
                                      ],
                                    ),
                                    const SizedBox(height: 12),

                                    // Four Metric Cards - always rendered, showing "No data yet" if reading is null
                                    GridView.count(
                                      crossAxisCount: MediaQuery.of(context).size.width >= 700 ? 2 : 1,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      childAspectRatio: 2.6,
                                      children: [
                                        _metricCard(context, 'Temperature', reading?.temperatureC != null ? '${reading!.temperatureC}' : 'No data yet', '°C', Icons.thermostat, tempColor, [22, 23, 24, 25, reading?.temperatureC ?? 24], textColor),
                                        _metricCard(context, 'Humidity', reading?.humidityPct != null ? '${reading!.humidityPct}' : 'No data yet', '%', Icons.water_drop, humidityColor, [50, 48, 52, 49, reading?.humidityPct ?? 50], textColor),
                                        _metricCard(context, 'Gas level (MQ135)', reading?.gasRaw != null ? '${reading!.gasRaw}' : 'No data yet', 'raw ADC (uncalibrated)', Icons.air, gasColor, [1200, 1300, 1500, 1400, (reading?.gasRaw ?? 1300).toDouble()], textColor),
                                        _metricCard(context, 'Dust particles', reading?.dustPcs != null ? '${reading!.dustPcs}' : 'No data yet', 'pcs/0.01cf (approximate)', Icons.grain, dustColor, [200, 250, 300, 350, reading?.dustPcs ?? 250], textColor),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        TextButton(
                                          onPressed: hasReadings
                                              ? () {
                                                  ref.read(historyViewModelProvider.notifier).setLocation(loc.id);
                                                  context.go('/history');
                                                }
                                              : null,
                                          child: const Text('View history'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _metricCard(BuildContext context, String label, String value, String unit, IconData icon, Color metricColor, List<double> sparklineSpots, Color textColor) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.grey),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 3, color: metricColor),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: metricColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(icon, size: 16, color: metricColor),
                          ),
                          const SizedBox(width: 8),
                          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textColor)),
                        ],
                      ),
                      // Mini trend line preview
                      SizedBox(
                        width: 45,
                        height: 18,
                        child: LineChart(
                          LineChartData(
                            gridData: FlGridData(show: false),
                            titlesData: FlTitlesData(show: false),
                            borderData: FlBorderData(show: false),
                            lineBarsData: [
                              LineChartBarData(
                                spots: sparklineSpots.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
                                isCurved: true,
                                color: metricColor,
                                barWidth: 1.5,
                                dotData: FlDotData(show: false),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          value,
                          style: TextStyle(fontSize: value == 'No data yet' ? 14 : 18, fontWeight: FontWeight.w700, fontFamily: 'monospace', color: textColor),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (value != 'No data yet')
                        Text(unit, style: TextStyle(fontSize: 9, color: textColor.withOpacity(0.6))),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
