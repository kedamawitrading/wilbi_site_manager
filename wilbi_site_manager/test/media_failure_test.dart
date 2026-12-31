import 'package:flutter_test/flutter_test.dart';

import 'package:wilbi_site_manager/features/sites/widgets/media_failure.dart';

void main() {
  test('Sanitize storage failures and classify browser transport errors', () {
    final rejected = TransferFailure(
      403,
      '<Error><Code>SignatureDoesNotMatch</Code><Message>private</Message>'
      '<RequestId>ABCDEF0123456789</RequestId></Error>',
    );
    if (rejected.retryable ||
        rejected.code != 'SignatureDoesNotMatch' ||
        rejected.requestId != 'ABCDEF0123456789' ||
        rejected.message.contains('private')) {
      throw StateError('Rejection diagnostic failed');
    }
    final unknown = TransferFailure(
      403,
      '<Code>private</Code><RequestId>private</RequestId>',
    );
    if (unknown.code != null ||
        unknown.requestId != null ||
        unknown.message.contains('private')) {
      throw StateError('Unexpected response content escaped');
    }
    if (!TransferFailure(0, '').message.contains('OPTIONS or PUT') ||
        !TransferFailure(503, '').retryable ||
        !TransferFailure(0, '', timedOut: true).message.contains('timed out')) {
      throw StateError('Transport classification failed');
    }
  });
}
