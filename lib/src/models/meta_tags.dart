class MetaTags {
  final Map<String, String> standard;
  final Map<String, String> openGraph;
  final Map<String, String> twitterCard;
  final Map<String, String> schema;

  /// Raw contents of every `<script type="application/ld+json">` block found
  /// on the page. A page can (and often does) embed more than one block.
  final List<String> jsonLdBlocks;
  final String? title;
  final List<String> images;
  final List<String> icons;

  const MetaTags({
    this.standard = const {},
    this.openGraph = const {},
    this.twitterCard = const {},
    this.schema = const {},
    this.jsonLdBlocks = const [],
    this.title,
    this.images = const [],
    this.icons = const [],
  });

  Map<String, dynamic> toJson() => {
    'standard': standard,
    'openGraph': openGraph,
    'twitterCard': twitterCard,
    'schema': schema,
    'jsonLdBlocks': jsonLdBlocks,
    'title': title,
    'images': images,
    'icons': icons,
  };
}
