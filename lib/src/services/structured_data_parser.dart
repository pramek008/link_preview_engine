import 'dart:convert';

import '../models/structured_data.dart';

/// Decodes raw JSON-LD blocks (from `<script type="application/ld+json">`)
/// into typed [StructuredData] instances.
///
/// Real-world JSON-LD is messy: `@type` can be a string or an array, the
/// top-level value can be a single object or an array of objects, and many
/// sites (notably WordPress/Yoast) wrap everything in an `@graph` array.
/// Malformed blocks are skipped individually rather than failing the whole
/// page's extraction.
class StructuredDataParser {
  const StructuredDataParser._();

  static List<StructuredData> parseAll(Iterable<String> jsonLdBlocks) {
    final results = <StructuredData>[];

    for (final block in jsonLdBlocks) {
      try {
        final decoded = jsonDecode(block);
        for (final item in _flatten(decoded)) {
          results.add(_parseOne(item));
        }
      } catch (_) {
        // Skip malformed block; don't fail the whole extraction.
      }
    }

    return results;
  }

  /// Unwraps top-level arrays and `@graph` wrappers into a flat list of
  /// schema.org objects.
  static Iterable<Map<String, dynamic>> _flatten(dynamic decoded) sync* {
    if (decoded is Map<String, dynamic>) {
      final graph = decoded['@graph'];
      if (graph is List) {
        for (final item in graph) {
          if (item is Map<String, dynamic>) yield item;
        }
      } else {
        yield decoded;
      }
    } else if (decoded is List) {
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          yield* _flatten(item);
        }
      }
    }
  }

  static StructuredData _parseOne(Map<String, dynamic> json) {
    final rawType = json['@type'];
    final typeStr = rawType is List
        ? (rawType.isNotEmpty ? rawType.first.toString() : '')
        : (rawType?.toString() ?? '');

    switch (typeStr) {
      case 'Article':
      case 'NewsArticle':
      case 'BlogPosting':
        return ArticleData(
          headline: json['headline'] as String?,
          author: _authorName(json['author']),
          datePublished: _parseIsoDate(json['datePublished']),
          dateModified: _parseIsoDate(json['dateModified']),
          image: _imageUrl(json['image']),
        );
      case 'Product':
        final aggregateRating =
            json['aggregateRating'] as Map<String, dynamic>?;
        final offers = json['offers'] as Map<String, dynamic>?;
        return ProductData(
          name: json['name'] as String?,
          price: _asDouble(offers?['price']),
          currency: offers?['priceCurrency'] as String?,
          rating: _asDouble(aggregateRating?['ratingValue']),
          ratingCount: _asInt(aggregateRating?['reviewCount']),
          availability: offers?['availability'] as String?,
          image: _imageUrl(json['image']),
        );
      case 'Recipe':
        return RecipeData(
          name: json['name'] as String?,
          ingredients: List<String>.from(
            json['recipeIngredient'] as List? ?? const [],
          ),
          cookTime: _parseIsoDuration(json['cookTime'] as String?),
          prepTime: _parseIsoDuration(json['prepTime'] as String?),
          servings: _asInt(json['recipeYield']),
        );
      case 'VideoObject':
        return VideoObjectData(
          name: json['name'] as String?,
          duration: _parseIsoDuration(json['duration'] as String?),
          thumbnailUrl: _imageUrl(json['thumbnailUrl']),
          uploadDate: _parseIsoDate(json['uploadDate']),
        );
      default:
        return UnknownStructuredData(type: typeStr, raw: json);
    }
  }

  static String? _authorName(dynamic author) {
    if (author is String) return author;
    if (author is Map<String, dynamic>) return author['name'] as String?;
    if (author is List && author.isNotEmpty) return _authorName(author.first);
    return null;
  }

  static String? _imageUrl(dynamic image) {
    if (image is String) return image;
    if (image is Map<String, dynamic>) return image['url'] as String?;
    if (image is List && image.isNotEmpty) return _imageUrl(image.first);
    return null;
  }

  static DateTime? _parseIsoDate(dynamic value) {
    if (value is! String) return null;
    return DateTime.tryParse(value);
  }

  static double? _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// Parses a schema.org ISO-8601 duration (e.g. `"PT1M33S"`, `"PT30M"`,
  /// `"P1DT2H"`) — Dart's [Duration] has no built-in ISO-8601 parser.
  static Duration? _parseIsoDuration(String? value) {
    if (value == null) return null;

    final match = RegExp(
      r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$',
    ).firstMatch(value);
    if (match == null) return null;

    final days = int.tryParse(match.group(1) ?? '') ?? 0;
    final hours = int.tryParse(match.group(2) ?? '') ?? 0;
    final minutes = int.tryParse(match.group(3) ?? '') ?? 0;
    final seconds = int.tryParse(match.group(4) ?? '') ?? 0;

    if (days == 0 && hours == 0 && minutes == 0 && seconds == 0) return null;

    return Duration(
      days: days,
      hours: hours,
      minutes: minutes,
      seconds: seconds,
    );
  }
}
