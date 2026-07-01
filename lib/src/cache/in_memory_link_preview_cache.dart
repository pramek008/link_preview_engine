import '../models/link_metadata.dart';
import 'link_preview_cache.dart';

/// Zero-setup [LinkPreviewCache] backed by a plain in-memory map.
///
/// Entries self-expire based on [ttl], compared against
/// `LinkMetadata.fetchedAt` at read time — there is no separate sweep step.
/// Cache is lost when the process exits; use a persistent implementation
/// (e.g. backed by Hive or SharedPreferences) if that matters for your app.
class InMemoryLinkPreviewCache implements LinkPreviewCache {
  final Duration ttl;
  final Map<String, LinkMetadata> _store = {};

  InMemoryLinkPreviewCache({this.ttl = const Duration(hours: 24)});

  @override
  Future<LinkMetadata?> get(String url) async {
    final entry = _store[url];
    if (entry == null) return null;

    if (DateTime.now().difference(entry.fetchedAt) > ttl) {
      _store.remove(url);
      return null;
    }

    return entry;
  }

  @override
  Future<void> set(String url, LinkMetadata metadata) async {
    _store[url] = metadata;
  }

  @override
  Future<void> clear(String url) async {
    _store.remove(url);
  }

  @override
  Future<void> clearAll() async {
    _store.clear();
  }
}
