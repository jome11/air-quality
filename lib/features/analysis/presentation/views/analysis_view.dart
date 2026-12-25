import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/csv_downloader.dart';
import '../../../../models/air_quality_models.dart';
import '../viewmodels/analysis_viewmodel.dart';

class AnalysisView extends ConsumerWidget {
  const AnalysisView({super.key});

  void _downloadReportTxt(AnalysisModel analysis) {
    final buffer = StringBuffer();
    buffer.writeln('AI DATA ANALYSIS REPORT');
    buffer.writeln('Generated at: ${formatAddisAbabaTime(analysis.generatedAt)} (UTC+3)');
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

    downloadCsvFile('ai_analysis_report.txt', buffer.toString());
  }

  String _formatFriendlyError(String? error) {
    if (error == null) return 'An unknown error occurred.';
    if (error.contains('404') || error.toLowerCase().contains('no readings')) {
      return 'No readings in that period. Please try a different time range.';
    }
    if (error.contains('429')) {
      return 'Too many requests. Please wait a moment before trying again.';
    }
    if (error.contains('502') || error.contains('503')) {
      return 'Server is temporarily unavailable (gateway or service error). Please retry.';
    }
    return error;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(analysisViewModelProvider);

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Air quality: AI Data Analysis',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            // Controls: Time range & Generate button
            Row(
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('24 Hours'),
                      selected: state.timeRange == '24h',
                      onSelected: (val) {
                        if (val) ref.read(analysisViewModelProvider.notifier).setTimeRange('24h');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('7 Days'),
                      selected: state.timeRange == '7d',
                      onSelected: (val) {
                        if (val) ref.read(analysisViewModelProvider.notifier).setTimeRange('7d');
                      },
                    ),
                    ChoiceChip(
                      label: const Text('30 Days'),
                      selected: state.timeRange == '30d',
                      onSelected: (val) {
                        if (val) ref.read(analysisViewModelProvider.notifier).setTimeRange('30d');
                      },
                    ),
                  ],
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: state.isLoading ? null : () => ref.read(analysisViewModelProvider.notifier).generateAnalysis(forceRegenerate: true),
                  child: const Text('Generate analysis'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (state.isLoading)
              const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(strokeWidth: 2)))
            else if (state.error != null)
              Center(
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, size: 40, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(_formatFriendlyError(state.error), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => ref.read(analysisViewModelProvider.notifier).generateAnalysis(forceRegenerate: true),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (state.analysis == null)
              const Center(child: Text('Click "Generate analysis" to view insights.'))
            else ...[
              // Results Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('AI Interpretation Report', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text('Generated at ${formatAddisAbabaTime(state.analysis!.generatedAt)} (UTC+3)', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                            ],
                          ),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  final txt = state.analysis!.report != null ? state.analysis!.report!.overview : state.analysis!.summary;
                                  Clipboard.setData(ClipboardData(text: txt));
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report copied to clipboard.')));
                                },
                                icon: const Icon(Icons.copy, size: 14),
                                label: const Text('Copy text'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: () => _downloadReportTxt(state.analysis!),
                                icon: const Icon(Icons.download, size: 14),
                                label: const Text('Download .txt'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      if (state.analysis!.report != null) ...[
                        Text(state.analysis!.report!.overview, style: const TextStyle(fontSize: 14, height: 1.5)),
                        const SizedBox(height: 16),
                        const Text('Metrics comparison:', style: TextStyle(fontWeight: FontWeight.w600)),
                        ...state.analysis!.report!.metrics.map((m) => Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text('• ${m.text}', style: const TextStyle(fontSize: 13, height: 1.4)),
                            )),
                        const SizedBox(height: 16),
                        const Text('Possible explanations:', style: TextStyle(fontWeight: FontWeight.w600)),
                        ...state.analysis!.report!.explanations.map((f) => Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text('• [${f.locationId.toUpperCase()}] ${f.text}', style: const TextStyle(fontSize: 13, height: 1.4)),
                            )),
                        const SizedBox(height: 16),
                        Text('Limitations: ${state.analysis!.report!.limitations}', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                        const SizedBox(height: 8),
                        Text('Conclusion: ${state.analysis!.report!.conclusion}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.4)),
                      ] else ...[
                        Text(state.analysis!.summary, style: const TextStyle(fontSize: 14, height: 1.5)),
                      ],
                      const SizedBox(height: 20),

                      // Data used / sample counts
                      if (state.analysis!.dataUsed.containsKey('sample_count')) ...[
                        Text('Sample counts used: ${state.analysis!.dataUsed['sample_count']}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                        const SizedBox(height: 8),
                      ],
                      Text(
                        'Based on data range: ${state.analysis!.dataUsed['from'] ?? ''} to ${state.analysis!.dataUsed['to'] ?? ''}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 12),

                      // Mandatory disclaimer
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.grey.withOpacity(0.3)),
                        ),
                        child: Text(
                          state.analysis!.disclaimer,
                          style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7), height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
