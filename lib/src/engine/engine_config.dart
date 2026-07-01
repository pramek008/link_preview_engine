/// Configuration for [LinkPreviewEngine].
class EngineConfig {
  final Duration timeout;
  final Duration connectTimeout;
  final int maxRedirects;
  final bool followRedirects;
  final bool enableCache;
  final Duration cacheDuration;
  final bool validateImages;
  final int maxImageSize;
  final List<String> allowedImageTypes;
  final Map<String, String> defaultHeaders;
  final bool enableJavaScript;
  final String userAgent;

  /// Optional sink for internal diagnostic messages. Silent by default;
  /// pass e.g. `print` or a logging package's function to see engine activity.
  final void Function(String message)? logger;

  const EngineConfig({
    this.timeout = const Duration(seconds: 15),
    this.connectTimeout = const Duration(seconds: 10),
    this.maxRedirects = 5,
    this.followRedirects = true,
    this.enableCache = true,
    this.cacheDuration = const Duration(hours: 24),
    this.validateImages = true,
    this.maxImageSize = 5 * 1024 * 1024, // 5MB
    this.allowedImageTypes = const ['jpg', 'jpeg', 'png', 'gif', 'webp'],
    this.defaultHeaders = const {
      'Accept':
          'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      'Accept-Language': 'en-US,en;q=0.5',
      'Accept-Encoding': 'gzip, deflate',
      'DNT': '1',
      'Connection': 'keep-alive',
      'Upgrade-Insecure-Requests': '1',
    },
    this.enableJavaScript = true,
    this.userAgent = 'WhatsApp/2.23.2.72 A',
    this.logger,
  });

  EngineConfig copyWith({
    Duration? timeout,
    Duration? connectTimeout,
    int? maxRedirects,
    bool? followRedirects,
    bool? enableCache,
    Duration? cacheDuration,
    bool? validateImages,
    int? maxImageSize,
    List<String>? allowedImageTypes,
    Map<String, String>? defaultHeaders,
    bool? enableJavaScript,
    String? userAgent,
    void Function(String message)? logger,
  }) {
    return EngineConfig(
      timeout: timeout ?? this.timeout,
      connectTimeout: connectTimeout ?? this.connectTimeout,
      maxRedirects: maxRedirects ?? this.maxRedirects,
      followRedirects: followRedirects ?? this.followRedirects,
      enableCache: enableCache ?? this.enableCache,
      cacheDuration: cacheDuration ?? this.cacheDuration,
      validateImages: validateImages ?? this.validateImages,
      maxImageSize: maxImageSize ?? this.maxImageSize,
      allowedImageTypes: allowedImageTypes ?? this.allowedImageTypes,
      defaultHeaders: defaultHeaders ?? this.defaultHeaders,
      enableJavaScript: enableJavaScript ?? this.enableJavaScript,
      userAgent: userAgent ?? this.userAgent,
      logger: logger ?? this.logger,
    );
  }
}
