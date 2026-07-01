import '../utils/url_validator.dart';
import '../exceptions/engine_exceptions.dart';
import 'http_service.dart';

class RedirectResolver {
  final HttpService httpService;

  const RedirectResolver({required this.httpService});

  Future<String> resolveFinalUrl(String url) async {
    if (!UrlValidator.isValid(url)) {
      throw InvalidUrlException(message: 'Invalid URL: $url');
    }

    try {
      final response = await httpService.fetchHtml(url);

      // Dio otomatis follow redirects, jadi response.realUri adalah final URL
      final finalUrl = response.realUri.toString();

      // Validasi final URL
      if (!UrlValidator.isValid(finalUrl)) {
        throw InvalidUrlException(message: 'Invalid final URL: $finalUrl');
      }

      return finalUrl;
    } catch (e) {
      if (e is LinkPreviewException) rethrow;

      throw NetworkException(
        message: 'Failed to resolve URL: $e',
        originalError: e,
      );
    }
  }

  Future<List<String>> resolveMultipleUrls(List<String> urls) async {
    final results = <String>[];

    for (final url in urls) {
      try {
        final finalUrl = await resolveFinalUrl(url);
        results.add(finalUrl);
      } catch (e) {
        // Skip invalid URLs, add original
        results.add(url);
      }
    }

    return results;
  }
}
