/// A single JSON-LD/schema.org object decoded from a page's
/// `<script type="application/ld+json">` blocks.
///
/// A page can embed more than one such block (and each block can itself be
/// an array, or wrap multiple items in an `@graph`), so
/// `LinkMetadata.structuredData` is always a list.
sealed class StructuredData {
  /// The raw schema.org `@type` value (e.g. `"Article"`, `"Product"`).
  final String type;

  const StructuredData({required this.type});

  Map<String, dynamic> toJson();

  /// Dispatches on the `type` discriminator written by [toJson], so a
  /// cached/persisted [StructuredData] round-trips back to its original
  /// subclass instead of degrading to [UnknownStructuredData].
  static StructuredData fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? '';
    switch (type) {
      case 'Article':
        return ArticleData(
          headline: json['headline'] as String?,
          author: json['author'] as String?,
          datePublished: _parseDate(json['datePublished']),
          dateModified: _parseDate(json['dateModified']),
          image: json['image'] as String?,
        );
      case 'Product':
        return ProductData(
          name: json['name'] as String?,
          price: (json['price'] as num?)?.toDouble(),
          currency: json['currency'] as String?,
          rating: (json['rating'] as num?)?.toDouble(),
          ratingCount: json['ratingCount'] as int?,
          availability: json['availability'] as String?,
          image: json['image'] as String?,
        );
      case 'Recipe':
        return RecipeData(
          name: json['name'] as String?,
          ingredients: List<String>.from(json['ingredients'] ?? const []),
          cookTime: _parseSeconds(json['cookTimeSeconds']),
          prepTime: _parseSeconds(json['prepTimeSeconds']),
          servings: json['servings'] as int?,
        );
      case 'VideoObject':
        return VideoObjectData(
          name: json['name'] as String?,
          duration: _parseSeconds(json['durationSeconds']),
          thumbnailUrl: json['thumbnailUrl'] as String?,
          uploadDate: _parseDate(json['uploadDate']),
        );
      default:
        return UnknownStructuredData(
          type: type,
          raw: Map<String, dynamic>.from(json['raw'] ?? const {}),
        );
    }
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is! String) return null;
    return DateTime.tryParse(value);
  }

  static Duration? _parseSeconds(dynamic value) {
    if (value is! num) return null;
    return Duration(seconds: value.toInt());
  }
}

class ArticleData extends StructuredData {
  final String? headline;
  final String? author;
  final DateTime? datePublished;
  final DateTime? dateModified;
  final String? image;

  const ArticleData({
    this.headline,
    this.author,
    this.datePublished,
    this.dateModified,
    this.image,
  }) : super(type: 'Article');

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'headline': headline,
    'author': author,
    'datePublished': datePublished?.toIso8601String(),
    'dateModified': dateModified?.toIso8601String(),
    'image': image,
  };
}

class ProductData extends StructuredData {
  final String? name;
  final double? price;
  final String? currency;
  final double? rating;
  final int? ratingCount;
  final String? availability;
  final String? image;

  const ProductData({
    this.name,
    this.price,
    this.currency,
    this.rating,
    this.ratingCount,
    this.availability,
    this.image,
  }) : super(type: 'Product');

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'name': name,
    'price': price,
    'currency': currency,
    'rating': rating,
    'ratingCount': ratingCount,
    'availability': availability,
    'image': image,
  };
}

class RecipeData extends StructuredData {
  final String? name;
  final List<String> ingredients;
  final Duration? cookTime;
  final Duration? prepTime;
  final int? servings;

  const RecipeData({
    this.name,
    this.ingredients = const [],
    this.cookTime,
    this.prepTime,
    this.servings,
  }) : super(type: 'Recipe');

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'name': name,
    'ingredients': ingredients,
    'cookTimeSeconds': cookTime?.inSeconds,
    'prepTimeSeconds': prepTime?.inSeconds,
    'servings': servings,
  };
}

class VideoObjectData extends StructuredData {
  final String? name;
  final Duration? duration;
  final String? thumbnailUrl;
  final DateTime? uploadDate;

  const VideoObjectData({
    this.name,
    this.duration,
    this.thumbnailUrl,
    this.uploadDate,
  }) : super(type: 'VideoObject');

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'name': name,
    'durationSeconds': duration?.inSeconds,
    'thumbnailUrl': thumbnailUrl,
    'uploadDate': uploadDate?.toIso8601String(),
  };
}

/// Preserves any schema.org `@type` not covered by a specific subclass
/// (e.g. `Organization`, `WebSite`, `BreadcrumbList`, `FAQPage`) so it isn't
/// silently dropped — these are extremely common alongside/instead of the
/// specifically-typed blocks above on real-world pages.
class UnknownStructuredData extends StructuredData {
  final Map<String, dynamic> raw;

  const UnknownStructuredData({required super.type, required this.raw});

  @override
  Map<String, dynamic> toJson() => {'type': type, 'raw': raw};
}
