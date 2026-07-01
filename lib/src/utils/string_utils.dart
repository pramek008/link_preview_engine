class StringUtils {
  static String cleanText(String? text) {
    if (text == null) return '';

    return text
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[\r\n\t]'), ' ')
        .trim();
  }

  static String truncate(String text, {int maxLength = 160}) {
    if (text.length <= maxLength) return text;

    final truncated = text.substring(0, maxLength);
    final lastSpace = truncated.lastIndexOf(' ');

    if (lastSpace > maxLength * 0.8) {
      return '${truncated.substring(0, lastSpace)}...';
    }

    return '$truncated...';
  }

  static bool isImageUrl(String url) {
    final extensions = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'];
    final lowercaseUrl = url.toLowerCase();

    return extensions.any((ext) => lowercaseUrl.contains('.$ext'));
  }

  static String? extractDomain(String? url) {
    if (url == null || url.isEmpty) return null;

    try {
      final uri = Uri.parse(url);
      return uri.host;
    } catch (e) {
      return null;
    }
  }
}
