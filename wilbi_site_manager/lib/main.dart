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

  ThemeData buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: Colors.deepPurple,
      brightness: brightness,
    );
    const cardRadius = BorderRadius.all(Radius.circular(16));
    const dialogRadius = BorderRadius.all(Radius.circular(20));
    const inputRadius = BorderRadius.all(Radius.circular(12));

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 1,
        shape: const RoundedRectangleBorder(borderRadius: cardRadius),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        elevation: 6,
        shape: const RoundedRectangleBorder(borderRadius: dialogRadius),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: const OutlineInputBorder(borderRadius: inputRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surfaceContainerHigh,
        elevation: 4,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        menuPadding: const EdgeInsets.symmetric(vertical: 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ToastificationWrapper(
      child: MaterialApp(
        title: 'WILBI Site Manager',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: themeMode,
        home: AuthGate(
          themeMode: themeMode,
          onThemeModeChanged: updateThemeMode,
        ),
      ),
    );
  }
}
