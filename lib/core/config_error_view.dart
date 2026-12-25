import 'package:flutter/material.dart';

class ConfigErrorView extends StatelessWidget {
  const ConfigErrorView({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Configuration Error',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'API_BASE_URL is not configured and USE_MOCK is false.\n\n'
                      'Please run the app by supplying the API base URL:\n'
                      'flutter run -d chrome --dart-define=API_BASE_URL=https://YOUR-WORKER.workers.dev\n\n'
                      'Or enable mock mode for local development:\n'
                      'flutter run -d chrome --dart-define=USE_MOCK=true',
                      style: TextStyle(fontSize: 14, height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
