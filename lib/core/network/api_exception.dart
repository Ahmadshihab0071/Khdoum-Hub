class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Machine-readable error code from the response body (e.g. `COURIER_BALANCE_LIMIT`).
  final String? code;

  /// The decoded error response body, when it is a JSON object.
  final Map<String, dynamic>? data;

  const ApiException(this.message, {this.statusCode, this.code, this.data});

  @override
  String toString() => message;
}
