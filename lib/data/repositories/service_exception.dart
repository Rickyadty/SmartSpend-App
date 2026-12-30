class ServiceException implements Exception {
  const ServiceException(this.message, {this.statusCode = 500, this.code});

  final String message;
  final int statusCode;
  final String? code;

  @override
  String toString() => message;
}
