import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A [HttpClientAdapter] test double that returns a canned
/// (statusCode, body) pair for every request, decided by [responder].
///
/// Avoids any real network access — used to test [LinkPreviewEngine] and
/// friends against fixture HTML/JSON without depending on the network.
class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this.responder);

  final FutureOr<(int statusCode, String body)> Function(
    RequestOptions options,
  )
  responder;

  int callCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    callCount++;
    final (statusCode, body) = await responder(options);
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: ['text/html; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
