import 'package:flutter_test/flutter_test.dart';
import 'package:wilbi_site_manager/main.dart' as app;

void main() {
  const devUrl = 'https://zterorjmvxodsebfmygh.supabase.co';
  const prodUrl = 'https://ciigveiceamreqrvngvm.supabase.co';
  const sampleKey = 'sb_publishable_abcdefghijklmnopqrstuvwxyz';

  test('accepts the configured project for each environment', () {
    for (final (environment, url) in [
      ('development', devUrl),
      ('production', prodUrl),
    ]) {
      expect(
        app.validateAppConfiguration(
          environment: environment,
          url: url,
          publishableKey: sampleKey,
        ),
        isNull,
      );
    }
  });

  test('rejects missing, invalid, placeholder and mismatched settings', () {
    for (final (environment, url, key) in [
      ('', devUrl, sampleKey),
      ('staging', devUrl, sampleKey),
      ('development', '', sampleKey),
      ('development', prodUrl, sampleKey),
      ('production', devUrl, sampleKey),
      ('development', '$devUrl.example.com', sampleKey),
      ('development', devUrl, ''),
      ('development', devUrl, 'sb_publishable_REPLACE_ME_WITH_YOUR_KEY'),
      ('development', devUrl, 'sb_secret_abcdefghijklmnopqrstuvwxyz'),
    ]) {
      expect(
        app.validateAppConfiguration(
          environment: environment,
          url: url,
          publishableKey: key,
        ),
        isNotNull,
      );
    }
  });

  testWidgets('missing compile-time settings show a configuration error', (
    tester,
  ) async {
    await app.main();
    await tester.pump();
    expect(find.textContaining('WILBI configuration error'), findsOneWidget);
  });
}
