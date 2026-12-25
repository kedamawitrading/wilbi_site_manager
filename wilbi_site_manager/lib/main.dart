import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:toastification/toastification.dart';
import 'package:wilbi_site_manager/features/auth/auth_gate.dart';
import 'package:wilbi_site_manager/features/sites/sites_dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  //await Supabase.instance.client.auth.signOut();

  runApp(const WilbiApp());
}

class WilbiApp extends StatefulWidget {
  const WilbiApp({super.key});

  @override
  State<WilbiApp> createState() => _WilbiAppState();
}

class _WilbiAppState extends State<WilbiApp> {
  static const _themeModePreferenceKey = 'app_theme_mode';

  ThemeMode themeMode = ThemeMode.system;
  bool hasManualThemeSelection = false;

  @override
  void initState() {
    super.initState();
    loadThemeMode();
  }

  Future<void> loadThemeMode() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted || hasManualThemeSelection) return;

    final savedThemeMode = preferences.getString(_themeModePreferenceKey);
    final loadedThemeMode = switch (savedThemeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    setState(() => themeMode = loadedThemeMode);
  }

  Future<void> updateThemeMode(ThemeMode value) async {
    setState(() {
      hasManualThemeSelection = true;
      themeMode = value;
    });

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_themeModePreferenceKey, value.name);
  }

  @override
  Widget build(BuildContext context) {
    return ToastificationWrapper(
      child: MaterialApp(
        title: 'WILBI Site Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.deepPurple,
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        themeMode: themeMode,
        home: AuthGate(
          themeMode: themeMode,
          onThemeModeChanged: updateThemeMode,
        ),
      ),
    );
  }
}
