class TransferFailure implements Exception {
  final int status;
  final String? code;
  final String? requestId;
  final bool timedOut;
  final bool offline;

  TransferFailure(
    this.status,
    String xml, {
    String? headerId,
    this.timedOut = false,
    this.offline = false,
  }) : code = RegExp(
         r'<Code>(AccessDenied|InvalidAccessKeyId|SignatureDoesNotMatch|RequestTimeTooSkewed|NoSuchBucket|InvalidRequest|ExpiredToken|AuthorizationHeaderMalformed|RequestExpired|BadDigest|InvalidDigest|EntityTooLarge|InternalError|SlowDown)</Code>',
       ).firstMatch(xml)?.group(1),
       requestId = safeId(
         headerId ??
             RegExp(r'<RequestId>([a-fA-F0-9-]{8,64})</RequestId>')
                 .firstMatch(xml)
                 ?.group(1),
       );

  static String? safeId(String? value) =>
      value != null &&
          RegExp(r'^[A-Fa-f0-9]{8,64}(-[A-Z]{3})?$').hasMatch(value)
      ? value
      : null;

  bool get retryable =>
      status == 0 ||
      status == 408 ||
      status == 429 ||
      status >= 500 ||
      code == 'RequestExpired' ||
      code == 'ExpiredToken';
  String get message {
    if (timedOut) return 'PUT timed out.';
    if (offline) return 'PUT failed while offline.';
    if (status == 0) {
      return 'No readable PUT response. Check network and CORS (OPTIONS or PUT).';
    }
    return 'R2 PUT rejected (HTTP $status)${code == null ? "" : " · $code"}${requestId == null ? "" : " · Request $requestId"}.';
  }
}
