import '../exceptions/engine_exceptions.dart';

class UrlValidator {
  static final RegExp _urlRegex = RegExp(
    r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$',
    caseSensitive: false,
  );

  // Known tracking-only params that never identify content.
  static const _trackingParams = {
    // UTM (always safe)
    'utm_source', 'utm_medium', 'utm_campaign', 'utm_term', 'utm_content',
    'utm_id', 'utm_source_platform', 'utm_cid',
    // Click IDs
    'gclid', 'gclsrc', 'dclid', // Google Ads
    'fbclid', // Facebook
    'msclkid', // Microsoft/Bing
    'yclid', // Yandex
    // Social share tokens
    'igshid', 'igsh', // Instagram
    'is_copy_link', '_d', // TikTok
    // Email marketing
    'mc_cid', 'mc_eid', // MailChimp
    '_hsenc', '_hsmi', 'hsctaTracking', // HubSpot
    'mkt_tok', // Marketo
    // Cross-domain GA
    '_ga', '_gl',
  };

  static bool isValid(String url) {
    try {
      final uri = Uri.parse(url);
      return _urlRegex.hasMatch(url) &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          uri.host.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  static String normalize(String url) {
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }

    try {
      final uri = Uri.parse(url);
      final cleaned = _stripTrackingParams(uri);
      return cleaned.toString();
    } catch (e) {
      throw InvalidUrlException(message: 'Invalid URL format: $url');
    }
  }

  static Uri _stripTrackingParams(Uri uri) {
    if (uri.queryParameters.isEmpty) return uri;
    final kept = Map<String, String>.from(uri.queryParameters)
      ..removeWhere((k, _) => _trackingParams.contains(k.toLowerCase()));

    if (kept.isEmpty) {
      // `uri.replace(queryParameters: ...)` can't fully drop the query
      // component: passing null means "keep the original query" and
      // passing an empty map leaves a dangling `?`. Rebuild explicitly to
      // actually remove it.
      return Uri(
        scheme: uri.scheme,
        userInfo: uri.userInfo.isEmpty ? null : uri.userInfo,
        host: uri.host,
        port: uri.hasPort ? uri.port : null,
        path: uri.path,
        fragment: uri.fragment.isEmpty ? null : uri.fragment,
      );
    }

    return uri.replace(queryParameters: kept);
  }

  static String getDomain(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.host;
    } catch (e) {
      return '';
    }
  }

  static String getFaviconUrl(String url) {
    final domain = getDomain(url);
    if (domain.isEmpty) return '';

    final uri = Uri.parse(url);
    return '${uri.scheme}://$domain/favicon.ico';
  }
}
