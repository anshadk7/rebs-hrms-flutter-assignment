class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.isTimeout = false});

  final String message;
  final int? statusCode;
  final bool isTimeout;

  bool get isConflict => statusCode == 409;

  @override
  String toString() => message;
}
