import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:wilbi_site_manager/features/auth/login_page.dart';
import 'package:wilbi_site_manager/features/auth/recovery_password_page.dart';
import 'package:wilbi_site_manager/features/sites/sites_dashboard.dart';
import 'package:wilbi_site_manager/ui/widgets/app_alert.dart';
import 'package:wilbi_site_manager/models/user_profile.dart';
import 'package:wilbi_site_manager/features/auth/set_password_page.dart';

class AuthGate extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  const AuthGate({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final supabase = Supabase.instance.client;
  bool isPasswordRecovery = false;

  StreamSubscription<AuthState>? authSubscription;

  UserProfile? profile;
  bool isLoading = true;
  String? errorMessage;

  int requestVersion = 0;

  @override
  void initState() {
    super.initState();

    authSubscription = supabase.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        if (mounted) {
          setState(() {
            isPasswordRecovery = true;
          });
        }
      }

      if (data.event == AuthChangeEvent.signedOut) {
        if (mounted) {
          setState(() {
            isPasswordRecovery = false;
          });
        }
      }

      handleSession(data.session);
    });
  }

  Future<void> handleSession(Session? session) async {
    final currentRequest = ++requestVersion;

    if (session == null) {
      if (!mounted) return;

      setState(() {
        profile = null;
        isLoading = false;

        errorMessage = null;
      });

      return;
    }

    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await supabase
          .from('profiles')
          .select('id, full_name, role, is_active, must_change_password')
          .eq('id', session.user.id)
          .maybeSingle();

      if (!mounted || currentRequest != requestVersion) return;

      if (data == null) {
        setState(() {
          profile = null;
          isLoading = false;
          errorMessage = 'Your user profile could not be found.';
        });
        return;
      }

      final loadedProfile = UserProfile.fromMap(data);

      if (!loadedProfile.isActive) {
        setState(() {
          profile = null;
          isLoading = false;
          errorMessage = 'Your account is currently inactive.';
        });
        return;
      }

      setState(() {
        profile = loadedProfile;
        isLoading = false;
        errorMessage = null;
      });
    } catch (_) {
      if (!mounted || currentRequest != requestVersion) return;

      setState(() {
        profile = null;
        isLoading = false;
        errorMessage = 'Unable to load your user profile.';
      });
    }
  }

  @override
  void dispose() {
    authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isPasswordRecovery) {
      return RecoveryPasswordPage(
        onRecoveryComplete: () {
          setState(() {
            isPasswordRecovery = false;
          });

          handleSession(supabase.auth.currentSession);
        },
      );
    }
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (profile != null) {
      if (profile!.mustChangePassword) {
        return SetPasswordPage(
          onSetupComplete: () {
            handleSession(supabase.auth.currentSession);
          },
        );
      }

      return SitesDashboard(
        profile: profile!,
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
      );
    }
    if (errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppAlert(message: errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    await supabase.auth.signOut();
                  },
                  child: const Text('Return to Login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const LoginPage();
  }
}
