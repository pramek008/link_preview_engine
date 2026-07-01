import '../models/link_metadata.dart';

/// Pluggable cache used by [LinkPreviewEngine] to avoid refetching the same
/// URL. Implement this to back caching with Hive, SharedPreferences, SQLite,
/// or anything else; expiry policy (TTL) is entirely up to the
/// implementation — the interface itself carries no TTL parameter.
abstract class LinkPreviewCache {
  Future<LinkMetadata?> get(String url);

  Future<void> set(String url, LinkMetadata metadata);

  Future<void> clear(String url);

  Future<void> clearAll();
}
