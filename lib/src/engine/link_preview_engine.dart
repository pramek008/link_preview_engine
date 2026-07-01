import 'package:dio/dio.dart';

import '../cache/in_memory_link_preview_cache.dart';
import '../cache/link_preview_cache.dart';
import '../exceptions/engine_exceptions.dart';
import '../models/engine_result.dart';
import '../models/link_metadata.dart';
import '../services/html_parser.dart';
import '../services/http_service.dart';
import '../services/image_fetcher.dart';
import '../services/meta_extractor.dart';
import '../services/redirect_resolver.dart';
import '../utils/url_validator.dart';
import 'engine_config.dart';

/// Fetches and extracts link preview metadata (OpenGraph/Twitter Card/
/// standard meta, ranked content images, and JSON-LD structured data) for a
/// given URL.
class LinkPreviewEngine {
  final EngineConfig config;
  final LinkPreviewCache _cache;

  late final HttpService _httpService;
  late final RedirectResolver _redirectResolver;
  late final HtmlParser _htmlParser;
  late final MetaExtractor _metaExtractor;
  late final ImageFetcher _imageFetcher;

  /// [httpClientAdapter] is an advanced/testing hook — see
  /// [HttpService]'s constructor for details. Most consumers never need it.
  LinkPreviewEngine({
    EngineConfig? config,
    LinkPreviewCache? cache,
    HttpClientAdapter? httpClientAdapter,
  }) : config = config ?? const EngineConfig(),
       _cache = cache ?? InMemoryLinkPreviewCache() {
    _initializeServices(httpClientAdapter);
  }

  void _initializeServices(HttpClientAdapter? httpClientAdapter) {
    _httpService = HttpService(
      config: config,
      httpClientAdapter: httpClientAdapter,
    );
    _redirectResolver = RedirectResolver(httpService: _httpService);
    _htmlParser = HtmlParser();
    _metaExtractor = MetaExtractor();
    _imageFetcher = ImageFetcher(httpService: _httpService);
  }

  /// No-op today; reserved for [LinkPreviewCache] implementations that need
  /// async setup. Safe to call more than once.
  Future<void> initialize() async {}

  /// Fetch metadata for a single URL.
  Future<EngineResult> fetchMetadata(
    String url, {
    bool forceRefresh = false,
    bool autoSave = true,
  }) async {
    try {
      // Validate URL
      if (!UrlValidator.isValid(url)) {
        return EngineFailure(
          message: 'Invalid URL format',
          originalUrl: url,
          type: EngineErrorType.invalidUrl,
        );
      }

      final normalizedUrl = UrlValidator.normalize(url);

      // Check cache first (unless force refresh)
      if (!forceRefresh) {
        final cached = await _cache.get(normalizedUrl);
        if (cached != null) {
          return EngineSuccess(cached);
        }
      }

      config.logger?.call('Fetching from network: $normalizedUrl');

      // Resolve redirects
      final finalUrl = await _redirectResolver.resolveFinalUrl(normalizedUrl);

      // Fetch HTML content
      final response = await _httpService.fetchHtml(finalUrl);
      final htmlContent = response.data ?? '';

      // Parse HTML and extract meta tags
      final metaTags = await _htmlParser.parseHtml(htmlContent, finalUrl);

      // Extract metadata from meta tags
      var metadata = _metaExtractor.extractMetadata(
        metaTags: metaTags,
        originalUrl: url,
        finalUrl: finalUrl,
      );

      // Validate, optimize, and collect candidate images in one pass.
      // The ranked list powers the image chooser; the top entry is the best image.
      if (config.validateImages &&
          (metaTags.images.isNotEmpty || metadata.imageUrl != null)) {
        final metaImages = [if (metadata.imageUrl != null) metadata.imageUrl!];

        final ranked = await _imageFetcher.getRankedImageUrls(
          metaTags.images, // Content images from HTML
          metaImages: metaImages, // Meta tag images
          baseUrl: finalUrl,
        );

        if (ranked.isNotEmpty) {
          metadata = metadata.copyWith(
            imageUrl: ranked.first,
            imageCandidates: ranked,
          );
        }
      }

      config.logger?.call('Metadata fetched successfully for: $finalUrl');

      // Save to cache
      if (autoSave) {
        await _cache.set(normalizedUrl, metadata);
      }

      return EngineSuccess(metadata);
    } on LinkPreviewException catch (e) {
      return EngineFailure(
        message: e.message,
        originalUrl: url,
        type: e.type,
        originalError: e,
      );
    } catch (e) {
      return EngineFailure(
        message: 'Unexpected error: $e',
        originalUrl: url,
        type: EngineErrorType.unknown,
        originalError: e,
      );
    }
  }

  /// Fetch metadata for multiple URLs, processed in batches to avoid
  /// overwhelming the source servers.
  Future<List<EngineResult>> fetchMultipleMetadata(
    List<String> urls, {
    bool forceRefresh = false,
    bool autoSave = true,
    int batchSize = 5,
  }) async {
    final results = <EngineResult>[];

    for (int i = 0; i < urls.length; i += batchSize) {
      final batch = urls.skip(i).take(batchSize);
      final batchResults = await Future.wait(
        batch.map(
          (url) => fetchMetadata(
            url,
            forceRefresh: forceRefresh,
            autoSave: autoSave,
          ),
        ),
      );
      results.addAll(batchResults);

      if (i + batchSize < urls.length) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }

    return results;
  }

  /// Check if a URL currently has a live (non-expired) cache entry.
  Future<bool> isCached(String url) async {
    try {
      final normalizedUrl = UrlValidator.normalize(url);
      final cached = await _cache.get(normalizedUrl);
      return cached != null;
    } catch (e) {
      return false;
    }
  }

  /// Get existing cached metadata for a URL, without fetching.
  Future<LinkMetadata?> getMetadata(String url) async {
    try {
      final normalizedUrl = UrlValidator.normalize(url);
      return await _cache.get(normalizedUrl);
    } catch (e) {
      return null;
    }
  }

  /// Clear the cache entry for a specific URL.
  Future<void> clearCache(String url) async {
    final normalizedUrl = UrlValidator.normalize(url);
    await _cache.clear(normalizedUrl);
  }

  /// Clear all cache entries.
  Future<void> clearAllCache() async {
    await _cache.clearAll();
  }

  /// Dispose resources held by the engine (the underlying HTTP client).
  Future<void> dispose() async {
    _httpService.dispose();
  }
}
