import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/src/services/html_parser.dart';

void main() {
  final parser = HtmlParser();
  const baseUrl = 'https://example.com/article';

  group('HtmlParser.parseHtml', () {
    test('extracts OpenGraph tags', () async {
      final result = await parser.parseHtml('''
        <html><head>
          <meta property="og:title" content="OG Title">
          <meta property="og:description" content="OG Description">
          <meta property="og:image" content="https://example.com/og.jpg">
        </head></html>
      ''', baseUrl);

      expect(result.openGraph['og:title'], 'OG Title');
      expect(result.openGraph['og:description'], 'OG Description');
      expect(result.openGraph['og:image'], 'https://example.com/og.jpg');
    });

    test('extracts Twitter Card tags separately from OG', () async {
      final result = await parser.parseHtml('''
        <html><head>
          <meta name="twitter:title" content="Twitter Title">
        </head></html>
      ''', baseUrl);

      expect(result.twitterCard['twitter:title'], 'Twitter Title');
      expect(result.openGraph, isEmpty);
    });

    test('falls back to standard meta and document title', () async {
      final result = await parser.parseHtml('''
        <html><head>
          <title>Document Title</title>
          <meta name="description" content="Standard description">
        </head></html>
      ''', baseUrl);

      expect(result.title, 'Document Title');
      expect(result.standard['description'], 'Standard description');
    });

    test('captures multiple JSON-LD blocks', () async {
      final result = await parser.parseHtml('''
        <html><head>
          <script type="application/ld+json">{"@type": "Article"}</script>
          <script type="application/ld+json">{"@type": "Product"}</script>
        </head></html>
      ''', baseUrl);

      expect(result.jsonLdBlocks, hasLength(2));
      expect(result.jsonLdBlocks[0], contains('Article'));
      expect(result.jsonLdBlocks[1], contains('Product'));
    });

    test('extracts favicon/icon links, resolved against baseUrl', () async {
      final result = await parser.parseHtml('''
        <html><head>
          <link rel="icon" href="/favicon.png">
        </head></html>
      ''', baseUrl);

      expect(result.icons, ['https://example.com/favicon.png']);
    });

    test('ranks a featured content image above a sidebar image', () async {
      final result = await parser.parseHtml('''
        <html><body>
          <div class="sidebar"><img src="/sidebar.jpg" width="300" height="300"></div>
          <div class="article-content">
            <img class="featured-image" src="/featured.jpg" width="800" height="600">
          </div>
        </body></html>
      ''', baseUrl);

      expect(result.images.first, 'https://example.com/featured.jpg');
    });

    test('skips icons/placeholders/tiny images from content images', () async {
      final result = await parser.parseHtml('''
        <html><body>
          <img src="/logo-small.png" width="500" height="500">
          <img src="/placeholder.jpg" width="500" height="500">
          <img src="/tiny.jpg" width="50" height="50">
          <img class="article" src="/real-content.jpg" width="600" height="400">
        </body></html>
      ''', baseUrl);

      expect(result.images, ['https://example.com/real-content.jpg']);
    });
  });
}
