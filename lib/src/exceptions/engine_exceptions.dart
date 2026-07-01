import '../models/engine_result.dart';

class LinkPreviewException implements Exception {
  final String message;
  final EngineErrorType type;
  final dynamic originalError;
  final StackTrace? stackTrace;

  const LinkPreviewException({
    required this.message,
    required this.type,
    this.originalError,
    this.stackTrace,
  });

  @override
  String toString() => 'LinkPreviewException: $message';
}

class NetworkException extends LinkPreviewException {
  const NetworkException({
    required super.message,
    super.originalError,
    super.stackTrace,
  }) : super(type: EngineErrorType.networkError);
}

class ParseException extends LinkPreviewException {
  const ParseException({
    required super.message,
    super.originalError,
    super.stackTrace,
  }) : super(type: EngineErrorType.parseError);
}

class InvalidUrlException extends LinkPreviewException {
  const InvalidUrlException({
    required super.message,
    super.originalError,
    super.stackTrace,
  }) : super(type: EngineErrorType.invalidUrl);
}

class TimeoutException extends LinkPreviewException {
  const TimeoutException({
    required super.message,
    super.originalError,
    super.stackTrace,
  }) : super(type: EngineErrorType.timeout);
}
