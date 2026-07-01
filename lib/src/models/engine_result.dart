import 'package:equatable/equatable.dart';
import 'link_metadata.dart';

sealed class EngineResult extends Equatable {
  const EngineResult();
}

class EngineSuccess extends EngineResult {
  final LinkMetadata metadata;

  const EngineSuccess(this.metadata);

  @override
  List<Object> get props => [metadata];
}

class EngineFailure extends EngineResult {
  final String message;
  final String? originalUrl;
  final EngineErrorType type;
  final dynamic originalError;

  const EngineFailure({
    required this.message,
    this.originalUrl,
    required this.type,
    this.originalError,
  });

  @override
  List<Object?> get props => [message, originalUrl, type, originalError];
}

enum EngineErrorType {
  invalidUrl,
  networkError,
  timeout,
  parseError,
  redirectError,
  rateLimited,
  unknown,
}
