import 'package:flutter/material.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Air quality: About & methodology',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'IoT Air Quality Monitoring Project',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'This project compares real-time air quality between monitored locations in Addis Ababa. '
                      'Each station uses an ESP32 node measuring temperature, humidity, gas, and particulate matter, publishing readings to a FastAPI backend.',
                      style: TextStyle(height: 1.5, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Sensors & Specifications',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: const [
                    _SensorRow(
                      name: 'DHT22',
                      measures: 'Temperature & Humidity',
                      unit: '°C / %',
                      desc: 'Digital capacitive humidity sensor and thermistor for ambient meteorological readings.',
                    ),
                    Divider(height: 24),
                    _SensorRow(
                      name: 'MQ135',
                      measures: 'Air Quality / Gases (NH3, NOx, Alcohol, Benzene, Smoke, CO2)',
                      unit: 'Raw ADC (0-4095)',
                      desc: 'Gas sensor sensitive to various noxious gases. Values are uncalibrated raw analog-to-digital converter readings.',
                    ),
                    Divider(height: 24),
                    _SensorRow(
                      name: 'DSM501A',
                      measures: 'Dust / Particulate Matter',
                      unit: 'pcs / 0.01 cubic feet',
                      desc: 'Optical dust sensor measuring particle concentration. Approximate count per 0.01 cubic feet.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Disclaimer: Gas and dust values are relative, uncalibrated readings and not lab-accurate. '
                  'Sensors from different nodes can differ slightly. Comparisons are indicative and qualitative, not certified measurements.',
                  style: TextStyle(fontSize: 13, height: 1.4, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SensorRow extends StatelessWidget {
  final String name;
  final String measures;
  final String unit;
  final String desc;

  const _SensorRow({
    required this.name,
    required this.measures,
    required this.unit,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
            Chip(label: Text(unit, style: const TextStyle(fontSize: 11))),
          ],
        ),
        const SizedBox(height: 4),
        Text('Measures: $measures', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey.shade700, fontSize: 13)),
        const SizedBox(height: 4),
        Text(desc, style: const TextStyle(fontSize: 13, height: 1.4)),
      ],
    );
  }
}
