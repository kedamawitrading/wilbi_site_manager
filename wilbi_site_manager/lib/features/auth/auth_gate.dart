import 'dart:async';

import 'session_validation.dart';
import '../../ui/widgets/app_feedback.dart';
import 'network_stub.dart' if (dart.library.js_interop) 'network_web.dart';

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

class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  final auth = Supabase.instance.client.auth;
  late final StreamSubscription<AuthState> events;
  late final StreamSubscription<void> connectivity;
  late final Timer timer;
  UserProfile? profile;
  String? assignments, errorMessage, identity;
  bool recovery = false, busy = false, queued = false, retryable = false;
  bool refreshing = false;
  int version = 0, dashboardVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    validationRequests.addListener(validate);
    connectivity = onlineEvents().listen((_) => validate());
    events = auth.onAuthStateChange.listen(
      (event) {
        if (!mounted) return;
        if (event.event == AuthChangeEvent.tokenRefreshed && refreshing) return;
        if (event.event == AuthChangeEvent.initialSession &&
            identity == event.session?.user.id) {
          return;
        }
        if (event.event == AuthChangeEvent.passwordRecovery) recovery = true;
        if (event.event == AuthChangeEvent.signedOut) recovery = false;
        validate();
      },
      onError: (Object error) {
        if (mounted && !busy) validate();
      },
    );
    // Bound stale permissions while the dashboard is idle, even when Realtime is unavailable.
    timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!busy &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        validate();
      }
    });
    validate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) validate();
  }

  void clearAccess() {
    profile = null;
    assignments = null;
    dashboardVersion++;
    sessionRoutes.dismissProtectedRoutes();
  }

  void validate() {
    if (!mounted) return;
    final id = auth.currentUser?.id;
    if (identity != id || id == null) {
      version++;
      queued = false;
      clearAccess();
      identity = id;
      errorMessage = null;
      retryable = false;
      if (id == null) recovery = false;
      setState(() {});
    }
    if (id == null) return;
    if (busy) {
      queued = true;
      return;
    }
    unawaited(check(id));
  }

  Future<Map<String, dynamic>> readState() async {
    final data = await Supabase.instance.client
        .rpc('app_session_state')
        .timeout(const Duration(seconds: 12));
    return data as Map<String, dynamic>;
  }

  Future<void> check(String id) async {
    busy = true;
    final current = version;
    bool valid() => mounted && version == current && auth.currentUser?.id == id;
    try {
      Map<String, dynamic> data;
      try {
        data = await readState();
      } on PostgrestException catch (e) {
        if (!valid() || !['PGRST301', 'PGRST303'].contains(e.code)) rethrow;
        refreshing = true;
        try {
          await auth.refreshSession().timeout(const Duration(seconds: 12));
        } finally {
          refreshing = false;
        }
        if (!valid()) return;
        data = await readState();
      }
      if (!valid() || queued) return;
      if (data['state'] != 'active') {
        final message = switch (data['state']) {
          'inactive' => 'Your account has been deactivated.',
          'expired' => 'Your session has expired. Sign in again.',
          _ => 'Your account has no application profile.',
        };
        await endSession(message);
        return;
      }
      final next = UserProfile.fromMap(data);
      if (next.id != id) throw StateError('Account changed');
      final sites = data['assignments']?.toString();
      final changed =
          profile != null &&
          (profile!.role != next.role ||
              profile!.mustChangePassword != next.mustChangePassword ||
              assignments != sites);
      if (changed || recovery) clearAccess();
      setState(() {
        profile = next;
        assignments = sites;
        errorMessage = null;
        retryable = false;
      });
      if (mounted && changed && !recovery && !next.mustChangePassword) {
        AppFeedback.show(
          context,
          'Your access has changed. Dashboard refreshed.',
        );
      }
    } catch (e) {
      if (!valid() || queued) return;
      if ((e is PostgrestException &&
              ['PGRST301', 'PGRST303'].contains(e.code)) ||
          e is AuthException &&
              (['400', '401', '403'].contains(e.statusCode) ||
                  [
                    'refresh_token_not_found',
                    'refresh_token_already_used',
                    'session_not_found',
                  ].contains(e.code))) {
        await endSession('Your session has expired. Sign in again.');
      } else {
        clearAccess();
        setState(() {
          retryable = true;
          errorMessage =
              'Unable to verify access. Check your connection and retry.';
        });
      }
    } finally {
      busy = false;
      if (mounted && queued) {
        queued = false;
        validate();
      }
    }
  }

  Future<void> endSession(String message) async {
    clearAccess();
    recovery = false;
    setState(() {
      errorMessage = message;
      retryable = false;
    });
    AppFeedback.show(context, message, type: AppFeedbackType.warning);
    try {
      await auth.signOut(scope: SignOutScope.local);
    } catch (_) {
      // Local access remains blocked if the server cannot be reached.
    }
  }

  @override
  void dispose() {
    version++;
    WidgetsBinding.instance.removeObserver(this);
    validationRequests.removeListener(validate);
    timer.cancel();
    connectivity.cancel();
    events.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: AppAlert(
              message: errorMessage!,
              action: Wrap(
                children: [
                  if (retryable)
                    TextButton(onPressed: validate, child: const Text('Retry')),
                  TextButton(
                    onPressed: () => auth.signOut(scope: SignOutScope.local),
                    child: const Text('Return to login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (identity == null) return const LoginPage();
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (recovery) {
      return RecoveryPasswordPage(
        onRecoveryComplete: () {
          setState(() => recovery = false);
          validate();
        },
      );
    }
    if (profile!.mustChangePassword) {
      return SetPasswordPage(onSetupComplete: validate);
    }
    return SitesDashboard(
      key: ValueKey(dashboardVersion),
      profile: profile!,
      themeMode: widget.themeMode,
      onThemeModeChanged: widget.onThemeModeChanged,
    );
  }
}
