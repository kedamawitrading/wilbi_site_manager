import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wilbi_site_manager/features/auth/session_validation.dart';

void main() {
  test('authorization errors request validation without exposing details', () {
    final initial = validationRequests.value;
    checkAccessFailure(Exception('network'));
    expect(validationRequests.value, initial);
    checkAccessFailure(
      const PostgrestException(message: 'private', code: '42501'),
    );
    checkAccessFailure('denied');
    expect(validationRequests.value, initial + 2);
  });

  testWidgets(
    'permission reset removes even a guarded gallery and its dialog',
    (tester) async {
      final routes = SessionRoutes();
      await tester.pumpWidget(
        MaterialApp(
          navigatorObservers: [routes],
          home: const Scaffold(body: Text('home')),
        ),
      );
      final context = tester.element(find.text('home'));
      showDialog<void>(
        context: context,
        builder: (_) => const PopScope(
          canPop: false,
          child: Dialog(child: Text('restricted')),
        ),
      );
      await tester.pumpAndSettle();
      showDialog<void>(
        context: context,
        builder: (_) => const Dialog(child: Text('confirm')),
      );
      await tester.pumpAndSettle();
      routes.dismissProtectedRoutes();
      await tester.pumpAndSettle();
      expect(find.text('restricted', skipOffstage: false), findsNothing);
      expect(find.text('confirm', skipOffstage: false), findsNothing);
      expect(find.text('home'), findsOneWidget);
    },
  );
}
