import 'features/auth/session_validation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:toastification/toastification.dart';
import 'package:wilbi_site_manager/features/auth/auth_gate.dart';

const _appEnvironment = String.fromEnvironment('APP_ENV');

String? validateAppConfiguration({
  required String environment,
  required String url,
  required String publishableKey,
}) {
  final projectRef = switch (environment) {
    'development' => 'zterorjmvxodsebfmygh',
    'production' => 'ciigveiceamreqrvngvm',
    _ => null,
  };
  if (projectRef == null) {
    return 'Set APP_ENV to development or production.';
  }

  final expectedUrl = 'https://$projectRef.supabase.co';
  if (url != expectedUrl && url != '$expectedUrl/') {
    return 'Set SUPABASE_URL to the Supabase project for APP_ENV.';
  }

  if (!RegExp(r'^sb_publishable_[A-Za-z0-9_-]{20,}$')
          .hasMatch(publishableKey) ||
      RegExp(
        r'placeholder|replace.me|your.key',
        caseSensitive: false,
      ).hasMatch(publishableKey)) {
    return 'Set SUPABASE_PUBLISHABLE_KEY to the project publishable key.';
  }
  return null;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const url = String.fromEnvironment('SUPABASE_URL');
  const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  final configurationError = validateAppConfiguration(
    environment: _appEnvironment,
    url: url,
    publishableKey: publishableKey,
  );
  if (configurationError != null) {
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('WILBI configuration error\n$configurationError'),
            ),
          ),
        ),
      ),
    );
    return;
  }

  await Supabase.initialize(url: url, publishableKey: publishableKey);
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
        builder: _appEnvironment == 'development'
            ? (context, child) => Banner(
                message: 'DEV',
                location: BannerLocation.bottomEnd,
                child: child,
              )
            : null,
        navigatorObservers: [sessionRoutes],
        home: AuthGate(
          themeMode: themeMode,
          onThemeModeChanged: updateThemeMode,
        ),
      ),
    );
  }
}
