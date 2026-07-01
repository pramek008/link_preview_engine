import 'package:equatable/equatable.dart';

import '../utils/fallback_image.dart';
import 'structured_data.dart';

class LinkMetadata extends Equatable {
  final String originalUrl;
  final String finalUrl;
  final String? title;
  final String? description;
  final String? imageUrl;
  final String? siteName;
  final String? author;
  final DateTime? publishDate;
  final String? faviconUrl;
  final Map<String, String> openGraph;
  final Map<String, String> twitterCard;
  final Map<String, String> rawMeta;
  final DateTime fetchedAt;
  final List<String> keywords;
  final String? baseUrl;

  /// Kandidat gambar lain (sudah divalidasi & di-ranking) untuk image chooser.
  final List<String> imageCandidates;

  /// Typed data decoded from the page's JSON-LD/schema.org blocks, if any.
  /// Purely additive — never influences [title]/[description]/[author]/
  /// [publishDate], which are always sourced from OG/Twitter/standard meta.
  final List<StructuredData> structuredData;

  const LinkMetadata({
    required this.originalUrl,
    required this.finalUrl,
    this.title,
    this.description,
    this.imageUrl,
    this.siteName,
    this.author,
    this.publishDate,
    this.faviconUrl,
    this.openGraph = const {},
    this.twitterCard = const {},
    this.rawMeta = const {},
    required this.fetchedAt,
    this.keywords = const [],
    this.baseUrl,
    this.imageCandidates = const [],
    this.structuredData = const [],
  });

  @override
  List<Object?> get props => [
    originalUrl,
    finalUrl,
    title,
    description,
    imageUrl,
    siteName,
    author,
    publishDate,
    faviconUrl,
    openGraph,
    twitterCard,
    rawMeta,
    fetchedAt,
    keywords,
    baseUrl,
    imageCandidates,
    structuredData,
  ];

  Map<String, dynamic> toJson() => {
    'originalUrl': originalUrl,
    'finalUrl': finalUrl,
    'title': title,
    'description': description,
    'imageUrl': imageUrl,
    'siteName': siteName,
    'author': author,
    'publishDate': publishDate?.toIso8601String(),
    'faviconUrl': faviconUrl,
    'openGraph': openGraph,
    'twitterCard': twitterCard,
    'rawMeta': rawMeta,
    'fetchedAt': fetchedAt.toIso8601String(),
    'keywords': keywords,
    'baseUrl': baseUrl,
    'imageCandidates': imageCandidates,
    'structuredData': structuredData.map((s) => s.toJson()).toList(),
  };

  factory LinkMetadata.fromJson(Map<String, dynamic> json) => LinkMetadata(
    originalUrl: json['originalUrl'],
    finalUrl: json['finalUrl'],
    title: json['title'],
    description: json['description'],
    imageUrl: json['imageUrl'],
    siteName: json['siteName'],
    author: json['author'],
    publishDate: json['publishDate'] != null
        ? DateTime.parse(json['publishDate'])
        : null,
    faviconUrl: json['faviconUrl'],
    openGraph: Map<String, String>.from(json['openGraph'] ?? {}),
    twitterCard: Map<String, String>.from(json['twitterCard'] ?? {}),
    rawMeta: Map<String, String>.from(json['rawMeta'] ?? {}),
    fetchedAt: DateTime.parse(json['fetchedAt']),
    keywords: List<String>.from(json['keywords'] ?? []),
    baseUrl: json['baseUrl'],
    imageCandidates: List<String>.from(json['imageCandidates'] ?? []),
    structuredData: (json['structuredData'] as List<dynamic>? ?? const [])
        .map((s) => StructuredData.fromJson(Map<String, dynamic>.from(s)))
        .toList(),
  );

  LinkMetadata copyWith({
    String? originalUrl,
    String? finalUrl,
    String? title,
    String? description,
    String? imageUrl,
    String? siteName,
    String? author,
    DateTime? publishDate,
    String? faviconUrl,
    Map<String, String>? openGraph,
    Map<String, String>? twitterCard,
    Map<String, String>? rawMeta,
    DateTime? fetchedAt,
    List<String>? keywords,
    String? baseUrl,
    List<String>? imageCandidates,
    List<StructuredData>? structuredData,
  }) {
    return LinkMetadata(
      originalUrl: originalUrl ?? this.originalUrl,
      finalUrl: finalUrl ?? this.finalUrl,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      siteName: siteName ?? this.siteName,
      author: author ?? this.author,
      publishDate: publishDate ?? this.publishDate,
      faviconUrl: faviconUrl ?? this.faviconUrl,
      openGraph: openGraph ?? this.openGraph,
      twitterCard: twitterCard ?? this.twitterCard,
      rawMeta: rawMeta ?? this.rawMeta,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      keywords: keywords ?? this.keywords,
      baseUrl: baseUrl ?? this.baseUrl,
      imageCandidates: imageCandidates ?? this.imageCandidates,
      structuredData: structuredData ?? this.structuredData,
    );
  }

  // Helper getters
  String get displayTitle => title ?? siteName ?? 'Untitled';
  String get displayUrl => finalUrl;
  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;
  bool get hasDescription => description != null && description!.isNotEmpty;

  /// [imageUrl] if one was found, otherwise a generated placeholder image
  /// seeded from [title]/[siteName]/[baseUrl]. Computed on demand — never
  /// persisted — so [imageUrl] itself stays an honest `null` when there's no
  /// real image; use this getter when you'd rather always have something to
  /// show.
  String? get displayImageUrl =>
      imageUrl ??
      FallbackImage.avatarUrl(seedText: title ?? siteName ?? baseUrl);

  /// Convenience accessor for the first [ArticleData] in [structuredData].
  ArticleData? get article =>
      structuredData.whereType<ArticleData>().firstOrNull;

  /// Convenience accessor for the first [ProductData] in [structuredData].
  ProductData? get product =>
      structuredData.whereType<ProductData>().firstOrNull;

  /// Convenience accessor for the first [RecipeData] in [structuredData].
  RecipeData? get recipe =>
      structuredData.whereType<RecipeData>().firstOrNull;

  /// Convenience accessor for the first [VideoObjectData] in [structuredData].
  VideoObjectData? get video =>
      structuredData.whereType<VideoObjectData>().firstOrNull;
}
