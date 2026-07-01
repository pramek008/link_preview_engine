import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/link_preview_engine.dart';

import '../helpers/fake_http_client_adapter.dart';

void main() {
  const articleHtml = '''
    <html><head>
      <meta property="og:title" content="Test Article">
      <meta property="og:description" content="A description">
      <meta property="og:image" content="https://example.com/hero.jpg">
      <script type="application/ld+json">
        {"@type": "Article", "headline": "Test Article", "author": "Jane Doe"}
      </script>
    </head></html>
  ''';

  const noImageHtml = '''
    <html><head>
      <meta property="og:title" content="No Image Here">
    </head></html>
  ''';

  LinkPreviewEngine buildEngine({
    required FakeHttpClientAdapter adapter,
    LinkPreviewCache? cache,
  }) {
    return LinkPreviewEngine(
      // Ranking/dimension probing would need to mock image HEAD/GET
      // requests too; disabled here so these tests stay focused on the
      // engine's own fetch/cache/error-handling logic (image ranking is
      // covered separately in image_fetcher_test.dart).
      config: const EngineConfig(validateImages: false),
      cache: cache,
      httpClientAdapter: adapter,
    );
  }

  group('LinkPreviewEngine.fetchMetadata — happy path', () {
    test('extracts OG metadata and structured data', () async {
      final adapter = FakeHttpClientAdapter((options) => (200, articleHtml));
      final engine = buildEngine(adapter: adapter);

      final result = await engine.fetchMetadata(
        'https://example.com/article',
      );

      expect(result, isA<EngineSuccess>());
      final metadata = (result as EngineSuccess).metadata;
      expect(metadata.title, 'Test Article');
      expect(metadata.description, 'A description');
      expect(metadata.imageUrl, 'https://example.com/hero.jpg');
      expect(metadata.article?.author, 'Jane Doe');
    });

    test(
      'imageUrl stays null (not auto-generated) when no image is found',
      () async {
        final adapter = FakeHttpClientAdapter(
          (options) => (200, noImageHtml),
        );
        final engine = buildEngine(adapter: adapter);

        final result = await engine.fetchMetadata(
          'https://example.com/no-image',
        );

        final metadata = (result as EngineSuccess).metadata;
        expect(metadata.imageUrl, isNull);
        // Fallback getter still gives callers something to show if they want it.
        expect(metadata.displayImageUrl, isNotNull);
      },
    );
  });

  group('LinkPreviewEngine.fetchMetadata — error paths', () {
    test('returns invalidUrl failure without making a network call', () async {
      final adapter = FakeHttpClientAdapter((options) => (200, articleHtml));
      final engine = buildEngine(adapter: adapter);

      final result = await engine.fetchMetadata('not a url');

      expect(result, isA<EngineFailure>());
      expect((result as EngineFailure).type, EngineErrorType.invalidUrl);
      expect(adapter.callCount, 0);
    });

    test('returns networkError failure on a non-200 response', () async {
      final adapter = FakeHttpClientAdapter((options) => (500, ''));
      final engine = buildEngine(adapter: adapter);

      final result = await engine.fetchMetadata('https://example.com/broken');

      expect(result, isA<EngineFailure>());
      expect((result as EngineFailure).type, EngineErrorType.networkError);
    });
  });

  group('LinkPreviewEngine caching', () {
    test('a second fetch for the same URL is served from cache', () async {
      final adapter = FakeHttpClientAdapter((options) => (200, articleHtml));
      final engine = buildEngine(adapter: adapter);
      const url = 'https://example.com/article';

      await engine.fetchMetadata(url);
      final callsAfterFirst = adapter.callCount;
      expect(callsAfterFirst, greaterThan(0));

      await engine.fetchMetadata(url);
      expect(adapter.callCount, callsAfterFirst);
    });

    test('forceRefresh bypasses the cache', () async {
      final adapter = FakeHttpClientAdapter((options) => (200, articleHtml));
      final engine = buildEngine(adapter: adapter);
      const url = 'https://example.com/article';

      await engine.fetchMetadata(url);
      final callsAfterFirst = adapter.callCount;

      await engine.fetchMetadata(url, forceRefresh: true);
      expect(adapter.callCount, greaterThan(callsAfterFirst));
    });

    test('expired cache entries are treated as a miss', () async {
      final adapter = FakeHttpClientAdapter((options) => (200, articleHtml));
      const url = 'https://example.com/article';
      final cache = InMemoryLinkPreviewCache(ttl: const Duration(hours: 1));
      await cache.set(
        url,
        LinkMetadata(
          originalUrl: url,
          finalUrl: url,
          title: 'Stale',
          fetchedAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      );
      final engine = buildEngine(adapter: adapter, cache: cache);

      final result = await engine.fetchMetadata(url);

      expect((result as EngineSuccess).metadata.title, 'Test Article');
      expect(adapter.callCount, greaterThan(0));
    });
  });

  group('LinkPreviewEngine.isCached / getMetadata / clearCache', () {
    test('isCached and getMetadata reflect cache state', () async {
      final adapter = FakeHttpClientAdapter((options) => (200, articleHtml));
      final engine = buildEngine(adapter: adapter);
      const url = 'https://example.com/article';

      expect(await engine.isCached(url), isFalse);
      expect(await engine.getMetadata(url), isNull);

      await engine.fetchMetadata(url);

      expect(await engine.isCached(url), isTrue);
      expect((await engine.getMetadata(url))?.title, 'Test Article');

      await engine.clearCache(url);
      expect(await engine.isCached(url), isFalse);
    });
  });
}
