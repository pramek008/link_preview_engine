/// A Flutter link preview engine: OpenGraph/Twitter Card/standard meta
/// extraction with priority fallback, intelligent multi-factor content-image
/// ranking, URL normalization (tracking-param stripping), typed JSON-LD
/// structured data (Article/Product/Recipe/VideoObject), a pluggable cache
/// layer, and an optional [LinkPreviewBuilder] widget for state management.
library;

export 'src/cache/in_memory_link_preview_cache.dart';
export 'src/cache/link_preview_cache.dart';
export 'src/engine/engine_config.dart';
export 'src/engine/link_preview_engine.dart';
export 'src/exceptions/engine_exceptions.dart';
export 'src/models/engine_result.dart';
export 'src/models/link_metadata.dart';
export 'src/models/structured_data.dart';
export 'src/utils/fallback_image.dart';
export 'src/utils/url_validator.dart';
export 'src/widgets/link_preview_builder.dart';
