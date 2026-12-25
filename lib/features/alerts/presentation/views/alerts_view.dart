import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../../../../models/air_quality_models.dart';
import '../viewmodels/alerts_viewmodel.dart';

class AlertsView extends ConsumerWidget {
  const AlertsView({super.key});

  IconData _getAlertIcon(AlertKind kind) {
    switch (kind) {
      case AlertKind.alert:
        return Icons.warning_amber_rounded;
      case AlertKind.normal:
        return Icons.check_circle_outline;
      case AlertKind.fault:
        return Icons.error_outline;
    }
  }

  Color _getAlertColor(AlertKind kind) {
    switch (kind) {
      case AlertKind.alert:
        return Colors.orange;
      case AlertKind.normal:
        return Colors.green;
      case AlertKind.fault:
        return Colors.red;
    }
  }

  String _getAlertKindLabel(AlertKind kind) {
    switch (kind) {
      case AlertKind.alert:
        return 'Alert';
      case AlertKind.normal:
        return 'Back to normal';
      case AlertKind.fault:
        return 'Sensor fault';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(alertsViewModelProvider);
    final textColor = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Air quality: Recent alerts',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: textColor),
                ),
                FutureBuilder(
                  future: ref.read(airQualityRepositoryProvider).getLocations(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox();
                    final locations = snapshot.data!;
                    return DropdownButton<String>(
                      value: state.locationId,
                      items: locations.map((loc) => DropdownMenuItem(value: loc.id, child: Text(loc.name))).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          ref.read(alertsViewModelProvider.notifier).setLocation(val);
                        }
                      },
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                  : state.error != null
                      ? Center(child: Text('Error: ${state.error}'))
                      : state.alerts.isEmpty
                          ? const Center(child: Text('No recent alerts for this location.'))
                          : RefreshIndicator(
                              onRefresh: () => ref.read(alertsViewModelProvider.notifier).fetchAlerts(),
                              child: ListView.builder(
                                itemCount: state.alerts.length,
                                itemBuilder: (context, index) {
                                  final alert = state.alerts[index];
                                  final color = _getAlertColor(alert.kind);
                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    child: ListTile(
                                      leading: Icon(_getAlertIcon(alert.kind), color: color),
                                      title: Text(alert.text, style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
                                      subtitle: Text(
                                        'Timestamp: ${formatAddisAbabaTime(alert.ts)} (UTC+3)',
                                        style: TextStyle(color: textColor.withOpacity(0.6)),
                                      ),
                                      trailing: Chip(
                                        label: Text(_getAlertKindLabel(alert.kind), style: TextStyle(fontSize: 11, color: color)),
                                        backgroundColor: color.withOpacity(0.1),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
