import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/src/engine/engine_config.dart';
import 'package:link_preview_engine/src/services/http_service.dart';
import 'package:link_preview_engine/src/services/image_fetcher.dart';

import '../helpers/fake_http_client_adapter.dart';

void main() {
  // Dimension probing always "fails" (404) here, so ranking falls back to
  // priority order alone (meta images before content images) — this keeps
  // the test independent of real image byte decoding.
  ImageFetcher buildFetcher() {
    final httpService = HttpService(
      config: const EngineConfig(),
      httpClientAdapter: FakeHttpClientAdapter((options) => (404, '')),
    );
    return ImageFetcher(httpService: httpService);
  }

  group('ImageFetcher.getRankedImageUrls', () {
    test('ranks meta images above content images', () async {
      final fetcher = buildFetcher();

      final ranked = await fetcher.getRankedImageUrls(
        ['https://example.com/content-photo.jpg'],
        metaImages: ['https://example.com/og-image.jpg'],
        baseUrl: 'https://example.com',
      );

      expect(ranked.first, 'https://example.com/og-image.jpg');
    });

    test('filters out obvious logo/icon/favicon content images', () async {
      final fetcher = buildFetcher();

      final ranked = await fetcher.getRankedImageUrls([
        'https://example.com/site-logo.png',
        'https://example.com/favicon-32.png',
        'https://example.com/content-photo.jpg',
      ], baseUrl: 'https://example.com');

      expect(ranked, ['https://example.com/content-photo.jpg']);
    });

    test('does not filter a meta image even if its URL says "logo"', () async {
      final fetcher = buildFetcher();

      final ranked = await fetcher.getRankedImageUrls(
        [],
        metaImages: ['https://example.com/brand-logo.png'],
        baseUrl: 'https://example.com',
      );

      expect(ranked, ['https://example.com/brand-logo.png']);
    });

    test('returns empty list when no candidates are given', () async {
      final fetcher = buildFetcher();
      expect(await fetcher.getRankedImageUrls([]), isEmpty);
    });
  });

  group('ImageFetcher.getBestImageUrl', () {
    test('returns the top-ranked candidate', () async {
      final fetcher = buildFetcher();

      final best = await fetcher.getBestImageUrl(
        ['https://example.com/content-photo.jpg'],
        metaImages: ['https://example.com/og-image.jpg'],
        baseUrl: 'https://example.com',
      );

      expect(best, 'https://example.com/og-image.jpg');
    });

    test('returns null when there are no candidates', () async {
      final fetcher = buildFetcher();
      expect(await fetcher.getBestImageUrl([]), isNull);
    });
  });
}
