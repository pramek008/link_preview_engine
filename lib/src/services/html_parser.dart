import 'dart:math' as math;

import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart' as dom;
import '../models/meta_tags.dart';
import '../exceptions/engine_exceptions.dart';
import '../utils/string_utils.dart';

class HtmlParser {
  Future<MetaTags> parseHtml(String htmlContent, String baseUrl) async {
    try {
      final document = html_parser.parse(htmlContent);

      return MetaTags(
        standard: _extractStandardMeta(document),
        openGraph: _extractOpenGraphMeta(document),
        twitterCard: _extractTwitterCardMeta(document),
        schema: _extractSchemaMeta(document),
        jsonLdBlocks: _extractJsonLdBlocks(document),
        title: _extractTitle(document),
        images: _extractContentImages(document, baseUrl),
        icons: _extractIcons(document, baseUrl),
      );
    } catch (e) {
      throw ParseException(
        message: 'Failed to parse HTML: $e',
        originalError: e,
      );
    }
  }

  Map<String, String> _extractStandardMeta(dom.Document document) {
    final meta = <String, String>{};

    final metaTags = document.querySelectorAll('meta[name], meta[property]');

    for (final tag in metaTags) {
      final name = tag.attributes['name'] ?? tag.attributes['property'];
      final content = tag.attributes['content'];

      if (name != null && content != null) {
        meta[name] = StringUtils.cleanText(content);
      }
    }

    return meta;
  }

  Map<String, String> _extractOpenGraphMeta(dom.Document document) {
    final og = <String, String>{};

    final ogTags = document.querySelectorAll('meta[property^="og:"]');

    for (final tag in ogTags) {
      final property = tag.attributes['property'];
      final content = tag.attributes['content'];

      if (property != null && content != null) {
        og[property] = StringUtils.cleanText(content);
      }
    }

    return og;
  }

  Map<String, String> _extractTwitterCardMeta(dom.Document document) {
    final twitter = <String, String>{};

    final twitterTags = document.querySelectorAll('meta[name^="twitter:"]');

    for (final tag in twitterTags) {
      final name = tag.attributes['name'];
      final content = tag.attributes['content'];

      if (name != null && content != null) {
        twitter[name] = StringUtils.cleanText(content);
      }
    }

    return twitter;
  }

  Map<String, String> _extractSchemaMeta(dom.Document document) {
    final schema = <String, String>{};

    final blocks = _extractJsonLdBlocks(document);
    if (blocks.isNotEmpty) {
      // Kept for backward-compatible callers; prefer `jsonLdBlocks` (plural)
      // since a page can have more than one JSON-LD block.
      schema['json-ld'] = blocks.last;
    }

    return schema;
  }

  List<String> _extractJsonLdBlocks(dom.Document document) {
    final blocks = <String>[];

    final scripts = document.querySelectorAll(
      'script[type="application/ld+json"]',
    );

    for (final script in scripts) {
      final content = script.innerHtml.trim();
      if (content.isNotEmpty) {
        blocks.add(content);
      }
    }

    return blocks;
  }

  String? _extractTitle(dom.Document document) {
    final titleElement = document.querySelector('title');
    return titleElement != null
        ? StringUtils.cleanText(titleElement.text)
        : null;
  }

  /// Enhanced image extraction with smart content analysis
  List<String> _extractContentImages(dom.Document document, String baseUrl) {
    final images = <String>[];
    final imageScores = <String, double>{};

    // Get all img elements with detailed analysis
    final imgTags = document.querySelectorAll('img[src]');

    for (final img in imgTags) {
      final src = img.attributes['src'];
      if (src == null || src.isEmpty) continue;

      final resolvedUrl = _resolveUrl(src, baseUrl);
      if (resolvedUrl.isEmpty) continue;

      // Skip obviously bad images
      if (_shouldSkipImage(resolvedUrl, img)) continue;

      // Calculate image score based on various factors
      final score = _calculateImageScore(img, resolvedUrl);
      imageScores[resolvedUrl] = score;
      images.add(resolvedUrl);
    }

    // Sort images by score (highest first)
    images.sort((a, b) => (imageScores[b] ?? 0).compareTo(imageScores[a] ?? 0));

    // Return top images (limit to avoid too many requests)
    return images.take(15).toList();
  }

  bool _shouldSkipImage(String imageUrl, dom.Element img) {
    final lowerUrl = imageUrl.toLowerCase();
    final alt = img.attributes['alt']?.toLowerCase() ?? '';
    final className = img.attributes['class']?.toLowerCase() ?? '';
    final id = img.attributes['id']?.toLowerCase() ?? '';

    // Skip common non-content images
    final skipPatterns = [
      'data:',
      '.svg',
      '.gif',
      'placeholder',
      'loading',
      'spinner',
      'icon',
      'emoji',
      'avatar-default',
      'logo-small',
      'badge',
      'button',
      'arrow',
      'star',
      'like',
      'share',
      'comment',
      'ad',
      'banner-small',
      'tracking',
      'pixel',
      '1x1',
    ];

    for (final pattern in skipPatterns) {
      if (lowerUrl.contains(pattern) ||
          alt.contains(pattern) ||
          className.contains(pattern) ||
          id.contains(pattern)) {
        return true;
      }
    }

    // Skip very small images (likely icons/decorative)
    final width = _parseNumeric(img.attributes['width']);
    final height = _parseNumeric(img.attributes['height']);

    if (width != null && height != null) {
      if (width < 100 || height < 100 || (width * height) < 15000) {
        return true;
      }
    }

    return false;
  }

  double _calculateImageScore(dom.Element img, String imageUrl) {
    double score = 0;

    final alt = img.attributes['alt']?.toLowerCase() ?? '';
    final className = img.attributes['class']?.toLowerCase() ?? '';
    final id = img.attributes['id']?.toLowerCase() ?? '';
    final src = imageUrl.toLowerCase();

    // Bonus points for good indicators
    final contentPatterns = [
      ('featured', 50),
      ('hero', 45),
      ('main', 40),
      ('primary', 35),
      ('article', 30),
      ('content', 25),
      ('post', 25),
      ('story', 25),
      ('cover', 30),
      ('thumbnail', 20),
      ('preview', 20),
      ('photo', 15),
      ('image', 10),
      ('picture', 10),
    ];

    for (final (pattern, points) in contentPatterns) {
      if (alt.contains(pattern) ||
          className.contains(pattern) ||
          id.contains(pattern) ||
          src.contains(pattern)) {
        score += points;
        break; // Don't double count
      }
    }

    // Dimension-based scoring
    final width = _parseNumeric(img.attributes['width']);
    final height = _parseNumeric(img.attributes['height']);

    if (width != null && height != null) {
      final area = width * height;
      final aspectRatio = width / height;

      // Prefer larger images
      if (area > 200000) {
        score += 30; // > 400x500
      } else if (area > 90000) {
        score += 20; // > 300x300
      } else if (area > 40000) {
        score += 10; // > 200x200
      }

      // Prefer good aspect ratios
      if (aspectRatio >= 0.7 && aspectRatio <= 1.8) {
        score += 15;
      } else if (aspectRatio >= 0.5 && aspectRatio <= 2.5) {
        score += 5;
      }
    }

    // Position-based scoring (earlier = better)
    final imgTags = img.parent?.querySelectorAll('img') ?? [];
    final index = imgTags.indexOf(img);
    if (index >= 0) {
      score += math.max(0, 20 - (index * 2)); // Earlier images get more points
    }

    // Parent element analysis
    final parent = img.parent;
    if (parent != null) {
      final parentClass = parent.attributes['class']?.toLowerCase() ?? '';

      if (parentClass.contains('article') ||
          parentClass.contains('content') ||
          parentClass.contains('main') ||
          parentClass.contains('post')) {
        score += 25;
      }

      if (parentClass.contains('header') ||
          parentClass.contains('hero') ||
          parentClass.contains('featured')) {
        score += 20;
      }

      // Penalize sidebar/footer images
      if (parentClass.contains('sidebar') ||
          parentClass.contains('footer') ||
          parentClass.contains('nav') ||
          parentClass.contains('menu')) {
        score -= 15;
      }
    }

    // URL path analysis
    final pathSegments = Uri.parse(imageUrl).pathSegments;
    for (final segment in pathSegments) {
      final lowerSegment = segment.toLowerCase();
      if ([
        'uploads',
        'content',
        'articles',
        'posts',
        'media',
      ].contains(lowerSegment)) {
        score += 10;
        break;
      }
    }

    return score;
  }

  double? _parseNumeric(String? value) {
    if (value == null) return null;

    // Remove 'px' or other units
    final cleaned = value.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(cleaned);
  }

  List<String> _extractIcons(dom.Document document, String baseUrl) {
    final icons = <String>[];

    final iconLinks = document.querySelectorAll(
      'link[rel*="icon"], link[rel="apple-touch-icon"]',
    );

    for (final link in iconLinks) {
      final href = link.attributes['href'];
      if (href != null) {
        icons.add(_resolveUrl(href, baseUrl));
      }
    }

    return icons;
  }

  String _resolveUrl(String url, String baseUrl) {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    if (url.startsWith('//')) {
      return 'https:$url';
    }

    try {
      final base = Uri.parse(baseUrl);
      final resolved = base.resolve(url);
      return resolved.toString();
    } catch (e) {
      return url;
    }
  }
}
