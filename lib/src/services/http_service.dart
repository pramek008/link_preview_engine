import 'package:dio/dio.dart';
import '../engine/engine_config.dart';
import '../exceptions/engine_exceptions.dart';

class HttpService {
  late final Dio _dio;
  final EngineConfig config;

  /// [httpClientAdapter] lets callers swap out the transport (e.g. a mock
  /// adapter in tests, or a custom adapter for proxying/certificate
  /// pinning) while keeping all of [config]'s options and headers.
  HttpService({required this.config, HttpClientAdapter? httpClientAdapter}) {
    _dio = Dio(
      BaseOptions(
        connectTimeout: config.connectTimeout,
        receiveTimeout: config.timeout,
        maxRedirects: config.maxRedirects,
        followRedirects: config.followRedirects,
        headers: {...config.defaultHeaders, 'User-Agent': config.userAgent},
      ),
    );

    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
    }

    _dio.interceptors.add(
      LogInterceptor(
        requestBody: false,
        responseBody: false,
        logPrint: (obj) {
          // Custom logging dapat ditambahkan di sini
        },
      ),
    );
  }
  Dio get dio => _dio;

  Future<Response<String>> fetchHtml(String url) async {
    try {
      final response = await _dio.get<String>(
        url,
        options: Options(
          headers: {'Accept': 'text/html,application/xhtml+xml'},
          responseType: ResponseType.plain,
        ),
      );

      if (response.statusCode != 200) {
        throw NetworkException(
          message: 'HTTP ${response.statusCode}: ${response.statusMessage}',
        );
      }

      return response;
    } on DioException catch (e) {
      throw _handleDioException(e);
    } catch (e) {
      throw NetworkException(message: 'Unexpected error: $e', originalError: e);
    }
  }

  Future<Response<List<int>>> fetchBytes(String url) async {
    try {
      final response = await _dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );

      if (response.statusCode != 200) {
        throw NetworkException(
          message: 'HTTP ${response.statusCode}: ${response.statusMessage}',
        );
      }

      return response;
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  Future<bool> validateImageUrl(String imageUrl) async {
    try {
      final response = await _dio.head(imageUrl);
      final contentType = response.headers.value('content-type');
      final contentLength = response.headers.value('content-length');

      if (contentType != null && !contentType.startsWith('image/')) {
        return false;
      }

      if (contentLength != null) {
        final size = int.tryParse(contentLength) ?? 0;
        if (size > config.maxImageSize) {
          return false;
        }
      }

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  LinkPreviewException _handleDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutException(
          message: 'Request timeout: ${e.message}',
          originalError: e,
        );
      case DioExceptionType.badResponse:
        return NetworkException(
          message:
              'HTTP ${e.response?.statusCode}: ${e.response?.statusMessage}',
          originalError: e,
        );
      case DioExceptionType.cancel:
        return NetworkException(message: 'Request cancelled', originalError: e);
      default:
        return NetworkException(
          message: 'Network error: ${e.message}',
          originalError: e,
        );
    }
  }

  void dispose() {
    _dio.close();
  }
}
