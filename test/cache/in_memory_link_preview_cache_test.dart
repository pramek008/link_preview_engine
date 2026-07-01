import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/link_preview_engine.dart';

LinkMetadata _metadata({DateTime? fetchedAt}) => LinkMetadata(
  originalUrl: 'https://example.com',
  finalUrl: 'https://example.com',
  title: 'Example',
  fetchedAt: fetchedAt ?? DateTime.now(),
);

void main() {
  group('InMemoryLinkPreviewCache', () {
    test('get returns null for a URL never set', () async {
      final cache = InMemoryLinkPreviewCache();
      expect(await cache.get('https://example.com'), isNull);
    });

    test('set then get returns the stored metadata', () async {
      final cache = InMemoryLinkPreviewCache();
      final metadata = _metadata();
      await cache.set('https://example.com', metadata);

      expect(await cache.get('https://example.com'), metadata);
    });

    test('clear removes a single entry', () async {
      final cache = InMemoryLinkPreviewCache();
      await cache.set('https://a.com', _metadata());
      await cache.set('https://b.com', _metadata());

      await cache.clear('https://a.com');

      expect(await cache.get('https://a.com'), isNull);
      expect(await cache.get('https://b.com'), isNotNull);
    });

    test('clearAll removes every entry', () async {
      final cache = InMemoryLinkPreviewCache();
      await cache.set('https://a.com', _metadata());
      await cache.set('https://b.com', _metadata());

      await cache.clearAll();

      expect(await cache.get('https://a.com'), isNull);
      expect(await cache.get('https://b.com'), isNull);
    });

    test('entries older than ttl are treated as expired', () async {
      final cache = InMemoryLinkPreviewCache(ttl: const Duration(hours: 1));
      final expired = _metadata(
        fetchedAt: DateTime.now().subtract(const Duration(hours: 2)),
      );
      await cache.set('https://example.com', expired);

      expect(await cache.get('https://example.com'), isNull);
    });

    test('entries within ttl are returned', () async {
      final cache = InMemoryLinkPreviewCache(ttl: const Duration(hours: 1));
      final fresh = _metadata(
        fetchedAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      await cache.set('https://example.com', fresh);

      expect(await cache.get('https://example.com'), fresh);
    });
  });
}
