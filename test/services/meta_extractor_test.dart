import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/src/models/meta_tags.dart';
import 'package:link_preview_engine/src/services/meta_extractor.dart';

void main() {
  final extractor = MetaExtractor();
  const originalUrl = 'https://example.com/a';
  const finalUrl = 'https://example.com/a';

  extractFor(MetaTags tags) => extractor.extractMetadata(
    metaTags: tags,
    originalUrl: originalUrl,
    finalUrl: finalUrl,
  );

  group('title/description priority: OG > Twitter > standard > document', () {
    test('prefers OG over Twitter and standard', () {
      final metadata = extractFor(
        const MetaTags(
          openGraph: {'og:title': 'OG'},
          twitterCard: {'twitter:title': 'Twitter'},
          standard: {'title': 'Standard'},
          title: 'Document',
        ),
      );
      expect(metadata.title, 'OG');
    });

    test('falls back to Twitter when OG missing', () {
      final metadata = extractFor(
        const MetaTags(
          twitterCard: {'twitter:title': 'Twitter'},
          standard: {'title': 'Standard'},
        ),
      );
      expect(metadata.title, 'Twitter');
    });

    test('falls back to document title when no meta tags present', () {
      final metadata = extractFor(const MetaTags(title: 'Document'));
      expect(metadata.title, 'Document');
    });
  });

  group('publish date parsing', () {
    test('parses ISO 8601 date-time', () {
      final metadata = extractFor(
        const MetaTags(
          openGraph: {'article:published_time': '2024-03-05T10:00:00Z'},
        ),
      );
      expect(metadata.publishDate, DateTime.parse('2024-03-05T10:00:00Z'));
    });

    test('parses US format MM/DD/YYYY', () {
      final metadata = extractFor(
        const MetaTags(standard: {'date': '03/05/2024'}),
      );
      expect(metadata.publishDate, DateTime(2024, 3, 5));
    });

    test('parses European format DD.MM.YYYY', () {
      final metadata = extractFor(
        const MetaTags(standard: {'date': '05.03.2024'}),
      );
      expect(metadata.publishDate, DateTime(2024, 3, 5));
    });
  });

  test('wires structured data from jsonLdBlocks additively', () {
    final metadata = extractFor(
      const MetaTags(
        openGraph: {'og:title': 'Real Title'},
        jsonLdBlocks: ['{"@type": "Article", "headline": "Different"}'],
      ),
    );

    // Additive only: title still comes from OG, not structured data.
    expect(metadata.title, 'Real Title');
    expect(metadata.structuredData, hasLength(1));
    expect(metadata.article?.headline, 'Different');
  });
}
