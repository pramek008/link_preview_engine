import '../models/meta_tags.dart';
import '../models/link_metadata.dart';
import '../services/structured_data_parser.dart';
import '../utils/constants.dart';
import '../utils/string_utils.dart';

class MetaExtractor {
  LinkMetadata extractMetadata({
    required MetaTags metaTags,
    required String originalUrl,
    required String finalUrl,
  }) {
    return LinkMetadata(
      originalUrl: originalUrl,
      finalUrl: finalUrl,
      baseUrl: _extractBaseUrl(finalUrl),
      title: _extractTitle(metaTags),
      description: _extractDescription(metaTags),
      imageUrl: _extractImageUrl(metaTags),
      siteName: _extractSiteName(metaTags),
      author: _extractAuthor(metaTags),
      publishDate: _extractPublishDate(metaTags),
      faviconUrl: _extractFaviconUrl(metaTags, finalUrl),
      keywords: _extractKeywords(metaTags),
      openGraph: metaTags.openGraph,
      twitterCard: metaTags.twitterCard,
      rawMeta: {
        ...metaTags.standard,
        ...metaTags.openGraph,
        ...metaTags.twitterCard,
      },
      fetchedAt: DateTime.now(),
      structuredData: StructuredDataParser.parseAll(metaTags.jsonLdBlocks),
    );
  }

  String? _extractBaseUrl(String url) {
    try {
      final uri = Uri.tryParse(url)?.origin;
      return uri;
    } catch (e) {
      return null;
    }
  }

  String? _extractTitle(MetaTags metaTags) {
    // Priority: OG > Twitter > Standard > Document title
    for (final tag in EngineConstants.metaTitleTags) {
      final value =
          metaTags.openGraph[tag] ??
          metaTags.twitterCard[tag] ??
          metaTags.standard[tag];

      if (value != null && value.isNotEmpty) {
        return StringUtils.truncate(value, maxLength: 100);
      }
    }

    // Fallback ke document title
    if (metaTags.title != null && metaTags.title!.isNotEmpty) {
      return StringUtils.truncate(metaTags.title!, maxLength: 100);
    }

    return null;
  }

  String? _extractDescription(MetaTags metaTags) {
    for (final tag in EngineConstants.metaDescriptionTags) {
      final value =
          metaTags.openGraph[tag] ??
          metaTags.twitterCard[tag] ??
          metaTags.standard[tag];
      if (value != null && value.isNotEmpty) {
        return StringUtils.truncate(value, maxLength: 300);
      }
    }

    return null;
  }

  String? _extractImageUrl(MetaTags metaTags) {
    for (final tag in EngineConstants.metaImageTags) {
      final value = metaTags.openGraph[tag] ?? metaTags.twitterCard[tag];

      if (value != null && value.isNotEmpty) {
        return value;
      }
    }

    // Fallback ke images yang di-extract dari HTML
    if (metaTags.images.isNotEmpty) {
      return metaTags.images.first;
    }

    return null;
  }

  String? _extractSiteName(MetaTags metaTags) {
    for (final tag in EngineConstants.metaSiteNameTags) {
      final value =
          metaTags.openGraph[tag] ??
          metaTags.twitterCard[tag] ??
          metaTags.standard[tag];

      if (value != null && value.isNotEmpty) {
        return value;
      }
    }

    return null;
  }

  String? _extractAuthor(MetaTags metaTags) {
    for (final tag in EngineConstants.metaAuthorTags) {
      final value =
          metaTags.openGraph[tag] ??
          metaTags.twitterCard[tag] ??
          metaTags.standard[tag];

      if (value != null && value.isNotEmpty) {
        return value;
      }
    }

    return null;
  }

  List<String> _extractKeywords(MetaTags metaTags) {
    for (final tag in EngineConstants.keywordsTags) {
      final value = metaTags.standard[tag];

      if (value != null && value.isNotEmpty) {
        final keywords = value
            .split(RegExp('[,|]'))
            .map((e) => e.trim())
            .toList();

        return keywords;
      }
    }

    return [];
  }

  DateTime? _extractPublishDate(MetaTags metaTags) {
    for (final tag in EngineConstants.metaPublishDateTags) {
      final value = metaTags.openGraph[tag] ?? metaTags.standard[tag];

      if (value != null && value.isNotEmpty) {
        try {
          return DateTime.parse(value);
        } catch (e) {
          // Try parsing different date formats
          final parsed = _parseFlexibleDate(value);
          if (parsed != null) return parsed;
        }
      }
    }

    return null;
  }

  String? _extractFaviconUrl(MetaTags metaTags, String finalUrl) {
    if (metaTags.icons.isNotEmpty) {
      return metaTags.icons.first;
    }

    // Fallback ke favicon.ico
    try {
      final uri = Uri.parse(finalUrl);
      return '${uri.scheme}://${uri.host}/favicon.ico';
    } catch (e) {
      return null;
    }
  }

  DateTime? _parseFlexibleDate(String dateStr) {
    final formats = [
      // ISO formats
      RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}'),
      // Date only
      RegExp(r'^\d{4}-\d{2}-\d{2}'),
      // US format
      RegExp(r'^\d{1,2}/\d{1,2}/\d{4}'),
      // European format
      RegExp(r'^\d{1,2}\.\d{1,2}\.\d{4}'),
    ];

    try {
      // Try standard ISO parsing first
      if (formats[0].hasMatch(dateStr)) {
        return DateTime.parse(dateStr);
      }

      // Try date only
      if (formats[1].hasMatch(dateStr)) {
        return DateTime.parse(dateStr);
      }

      // Try US format MM/DD/YYYY
      if (formats[2].hasMatch(dateStr)) {
        final parts = dateStr.split('/');
        if (parts.length == 3) {
          return DateTime(
            int.parse(parts[2]), // year
            int.parse(parts[0]), // month
            int.parse(parts[1]), // day
          );
        }
      }

      // Try European format DD.MM.YYYY
      if (formats[3].hasMatch(dateStr)) {
        final parts = dateStr.split('.');
        if (parts.length == 3) {
          return DateTime(
            int.parse(parts[2]), // year
            int.parse(parts[1]), // month
            int.parse(parts[0]), // day
          );
        }
      }
    } catch (e) {
      // Ignore unparseable date strings; caller treats this as "no date".
    }

    return null;
  }
}
