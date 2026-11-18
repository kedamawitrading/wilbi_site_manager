import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/features/sites/sites_dashboard.dart';

void main() {
  runApp(const WilbiApp());
}

class WilbiApp extends StatelessWidget {
  const WilbiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WILBI Site Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
        ),
        useMaterial3: true,
      ),
      home: const SitesDashboard(),
    );
  }
}