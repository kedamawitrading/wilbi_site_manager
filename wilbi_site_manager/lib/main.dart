import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wilbi_site_manager/features/sites/sites_dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  try {
    final response = await Supabase.instance.client
        .from('connection_test')
        .select();

    debugPrint('Supabase response: $response');
  } catch (error) {
    debugPrint('Supabase connection test failed: $error');
  }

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
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const SitesDashboard(),
    );
  }
}
