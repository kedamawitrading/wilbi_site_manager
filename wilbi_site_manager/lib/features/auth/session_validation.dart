import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final validationRequests = ValueNotifier<int>(0);
final sessionRoutes = SessionRoutes();

void checkAccessFailure(Object error) {
  if (error is AuthException ||
      error is FunctionException &&
          (error.status == 401 || error.status == 403) ||
      error is PostgrestException &&
          ['42501', 'P0001', 'PGRST301', 'PGRST303'].contains(error.code) ||
      error == 'denied') {
    validationRequests.value++;
  }
}

// Remove protected dialogs even when pending edits would normally prevent a pop.
class SessionRoutes extends NavigatorObserver {
  final _routes = <Route<dynamic>>{};
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) _routes.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.remove(route);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.remove(route);
  void dismissProtectedRoutes() {
    for (final route in _routes.toList().reversed) {
      if (route.isActive) navigator?.removeRoute(route);
    }
  }
}
