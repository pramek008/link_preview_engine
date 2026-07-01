import 'dart:async';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../utils/string_utils.dart';
import 'http_service.dart';

class ImageDimensions {
  final double width;
  final double height;
  final double area;

  const ImageDimensions({required this.width, required this.height})
    : area = width * height;

  @override
  String toString() => '${width}x$height (area: $area)';
}

class ImageCandidate {
  final String url;
  final ImageDimensions? dimensions;
  final int priority; // Higher = better
  final String source; // 'meta', 'content', 'fallback'

  const ImageCandidate({
    required this.url,
    this.dimensions,
    required this.priority,
    required this.source,
  });

  double get score {
    if (dimensions == null) return priority * 100;

    // Calculate score based on dimensions and priority
    final area = dimensions!.area;
    final aspectRatio = dimensions!.width / dimensions!.height;

    // Prefer images that are:
    // - Not too small (min 200x200)
    // - Not too large (max 1200x1200)
    // - Good aspect ratio (0.5 - 2.0)
    // - From reliable sources (meta tags)

    double dimensionScore = 1.0;

    if (area < 40000) {
      // < 200x200
      dimensionScore *= 0.5;
    } else if (area > 1440000) {
      // > 1200x1200
      dimensionScore *= 0.7;
    } else if (area > 90000) {
      // > 300x300
      dimensionScore *= 1.2;
    }

    // Aspect ratio scoring
    if (aspectRatio < 0.3 || aspectRatio > 3.0) {
      dimensionScore *= 0.3; // Very bad aspect ratio
    } else if (aspectRatio < 0.5 || aspectRatio > 2.0) {
      dimensionScore *= 0.6; // Poor aspect ratio
    } else if (aspectRatio >= 0.8 && aspectRatio <= 1.5) {
      dimensionScore *= 1.3; // Great aspect ratio
    }

    return priority * 100 * dimensionScore;
  }

  @override
  String toString() =>
      'ImageCandidate($url, $dimensions, priority: $priority, score: ${score.toStringAsFixed(1)})';
}

class ImageFetcher {
  final HttpService httpService;

  const ImageFetcher({required this.httpService});

  /// Get best image URL with intelligent selection based on dimensions and priority
  Future<String?> getBestImageUrl(
    List<String> imageUrls, {
    List<String> metaImages = const [],
    String? baseUrl,
  }) async {
    final candidates = await _buildRankedCandidates(
      imageUrls,
      metaImages: metaImages,
      baseUrl: baseUrl,
    );
    if (candidates.isEmpty) return null;
    return candidates.first.url;
  }

  /// Ranked, validated, content-quality image URLs for the image chooser.
  ///
  /// Reuses the same build → validate → dimension → score pipeline as
  /// [getBestImageUrl], then drops junk (tiny images, extreme aspect ratios,
  /// and obvious logos/icons/favicons/sprites) so the chooser only shows
  /// real content images — not the little logo in a site header.
  Future<List<String>> getRankedImageUrls(
    List<String> imageUrls, {
    List<String> metaImages = const [],
    String? baseUrl,
    int max = 8,
  }) async {
    final candidates = await _buildRankedCandidates(
      imageUrls,
      metaImages: metaImages,
      baseUrl: baseUrl,
    );

    final result = <String>[];
    for (final c in candidates) {
      if (_isJunkImage(c)) continue;
      if (result.contains(c.url)) continue;
      result.add(c.url);
      if (result.length >= max) break;
    }
    return result;
  }

  /// Build, validate, fetch dimensions for, and rank image candidates.
  Future<List<ImageCandidate>> _buildRankedCandidates(
    List<String> imageUrls, {
    List<String> metaImages = const [],
    String? baseUrl,
  }) async {
    if (imageUrls.isEmpty && metaImages.isEmpty) return [];

    // Create candidates with priorities
    final candidates = <ImageCandidate>[];

    // Meta images have highest priority
    for (int i = 0; i < metaImages.length; i++) {
      final url = _resolveImageUrl(metaImages[i], baseUrl);
      if (url != null && await _isValidImageUrl(url)) {
        candidates.add(
          ImageCandidate(
            url: url,
            priority: 100 - i, // First meta image gets priority 100
            source: 'meta',
          ),
        );
      }
    }

    // Content images have medium priority
    for (int i = 0; i < imageUrls.length && candidates.length < (10); i++) {
      // Limit to 10 to avoid too many requests
      final url = _resolveImageUrl(imageUrls[i], baseUrl);
      if (url != null &&
          await _isValidImageUrl(url) &&
          !candidates.any((c) => c.url == url)) {
        // Avoid duplicates
        candidates.add(
          ImageCandidate(
            url: url,
            priority: 50 - i, // First content image gets priority 50
            source: 'content',
          ),
        );
      }
    }

    if (candidates.isEmpty) return [];

    // Get dimensions for all candidates (in parallel, with limit)
    await _fetchDimensionsForCandidates(candidates);

    // Sort by score (highest first)
    candidates.sort((a, b) => b.score.compareTo(a.score));

    return candidates;
  }

  /// Heuristics to drop non-content images from the chooser.
  /// Meta-sourced images (the site's own og/twitter image) are trusted and
  /// only rejected if clearly tiny; content images get the full junk filter.
  bool _isJunkImage(ImageCandidate c) {
    final dims = c.dimensions;

    // Dimension-based rejection (applies to all sources)
    if (dims != null) {
      final longest = dims.width > dims.height ? dims.width : dims.height;
      if (longest < 200) return true; // too small (icon-sized)
      final ar = dims.height == 0 ? 0.0 : dims.width / dims.height;
      if (ar < 0.3 || ar > 3.0) return true; // sprite / thin banner strip
    }

    // URL keyword rejection — only for content images, so we never drop the
    // site's deliberately-chosen og/twitter preview image.
    if (c.source != 'meta') {
      final lower = c.url.toLowerCase();
      const junk = ['logo', 'icon', 'favicon', 'sprite', 'badge', 'avatar'];
      if (junk.any(lower.contains)) return true;
    }

    return false;
  }

  Future<void> _fetchDimensionsForCandidates(
    List<ImageCandidate> candidates,
  ) async {
    // Process in batches to avoid overwhelming the server
    const batchSize = 3;

    for (int i = 0; i < candidates.length; i += batchSize) {
      final batch = candidates.skip(i).take(batchSize);

      await Future.wait(
        batch.map((candidate) async {
          try {
            final dimensions = await _getImageDimensions(candidate.url);
            // Update candidate with dimensions (we need to modify the existing object)
            final index = candidates.indexOf(candidate);
            if (index != -1) {
              candidates[index] = ImageCandidate(
                url: candidate.url,
                dimensions: dimensions,
                priority: candidate.priority,
                source: candidate.source,
              );
            }
          } catch (e) {
            // Keep candidate without dimensions
          }
        }),
        eagerError: false, // Don't stop on errors
      );
    }
  }

  Future<ImageDimensions?> _getImageDimensions(String imageUrl) async {
    try {
      // Method 1: Try HEAD request to get dimensions from headers (fastest)
      final headDimensions = await _getDimensionsFromHeaders(imageUrl);
      if (headDimensions != null) return headDimensions;

      // Method 2: Download and decode image (slower but accurate)
      return await _getDimensionsFromBytes(imageUrl);
    } catch (e) {
      return null;
    }
  }

  Future<ImageDimensions?> _getDimensionsFromHeaders(String imageUrl) async {
    try {
      final response = await httpService.dio.head(imageUrl);

      // Some services provide image dimensions in headers
      final width =
          response.headers.value('x-image-width') ??
          response.headers.value('image-width');
      final height =
          response.headers.value('x-image-height') ??
          response.headers.value('image-height');

      if (width != null && height != null) {
        final w = double.tryParse(width);
        final h = double.tryParse(height);
        if (w != null && h != null) {
          return ImageDimensions(width: w, height: h);
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  Future<ImageDimensions?> _getDimensionsFromBytes(String imageUrl) async {
    try {
      // Download only first few KB to get dimensions (most formats store dimensions early)
      final response = await httpService.dio.get<List<int>>(
        imageUrl,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Range': 'bytes=0-8192'}, // First 8KB should be enough
        ),
      );

      if (response.data == null || response.data!.isEmpty) return null;

      final bytes = Uint8List.fromList(response.data!);

      // Try to decode dimensions from partial bytes
      final dimensions = await _decodeDimensionsFromBytes(bytes);
      if (dimensions != null) return dimensions;

      // If partial didn't work, download full image (as fallback)
      final fullResponse = await httpService.fetchBytes(imageUrl);
      if (fullResponse.data == null) return null;

      final fullBytes = Uint8List.fromList(fullResponse.data!);
      return await _decodeDimensionsFromBytes(fullBytes);
    } catch (e) {
      return null;
    }
  }

  Future<ImageDimensions?> _decodeDimensionsFromBytes(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;

      return ImageDimensions(
        width: image.width.toDouble(),
        height: image.height.toDouble(),
      );
    } catch (e) {
      return null;
    }
  }

  String? _resolveImageUrl(String imageUrl, String? baseUrl) {
    if (imageUrl.startsWith('data:') ||
        imageUrl.contains('.svg') ||
        imageUrl.contains('.gif')) {
      return null; // Skip data URLs, SVGs, and GIFs
    }

    if (imageUrl.startsWith('//')) {
      return 'https:$imageUrl';
    }

    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return imageUrl;
    }

    // Relative URL resolution
    if (baseUrl != null) {
      try {
        final base = Uri.parse(baseUrl);
        final resolved = base.resolve(imageUrl);
        return resolved.toString();
      } catch (e) {
        return null;
      }
    }

    return null;
  }

  Future<bool> _isValidImageUrl(String imageUrl) async {
    // Basic URL validation
    if (!StringUtils.isImageUrl(imageUrl) && !_isLikelyImageUrl(imageUrl)) {
      return false;
    }

    // Skip validation for performance in debug mode
    if (kDebugMode) return true;

    try {
      return await httpService.validateImageUrl(imageUrl);
    } catch (e) {
      return false;
    }
  }

  bool _isLikelyImageUrl(String url) {
    final lowerUrl = url.toLowerCase();

    // Check for image patterns in URL
    final imagePatterns = [
      'image',
      'img',
      'photo',
      'picture',
      'pic',
      'thumb',
      'thumbnail',
      'avatar',
      'logo',
      'banner',
      'cover',
      'og-image',
      'featured',
    ];

    return imagePatterns.any((pattern) => lowerUrl.contains(pattern)) ||
        url.contains('/uploads/') ||
        url.contains('/media/') ||
        url.contains('/images/') ||
        url.contains('/photos/');
  }

  Future<bool> validateImage(String imageUrl) async {
    return await _isValidImageUrl(imageUrl);
  }

  Future<List<String>> validateMultipleImages(List<String> imageUrls) async {
    final validImages = <String>[];

    for (final url in imageUrls) {
      if (await _isValidImageUrl(url)) {
        validImages.add(url);
      }
    }

    return validImages;
  }
}
