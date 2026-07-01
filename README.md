# link_preview_engine

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A Flutter link preview engine that goes further than the usual
title/description/image scrape:

- **Typed structured data** — parses embedded JSON-LD/schema.org blocks into
  typed Dart objects (`ArticleData`, `ProductData`, `RecipeData`,
  `VideoObjectData`). Get a product's price and rating, a recipe's
  ingredients and cook time, or a video's duration directly, instead of a
  raw JSON-LD string.
- **Smart image ranking** — scores every candidate image on the page
  (keywords, dimensions, aspect ratio, DOM position, parent element) and
  returns a ranked `imageCandidates` list, not just a single guess.
- **URL normalization** — strips 25+ tracking-only query params (`utm_*`,
  `fbclid`, `gclid`, `igshid`, `mc_cid`, ...) while preserving
  content-identifying ones.
- **`LinkPreviewBuilder`** — an optional, unopinionated widget that handles
  fetch/loading/error state (like `FutureBuilder`) without imposing a fixed
  card design.
- **Pluggable caching** — bring your own `LinkPreviewCache` (Hive,
  SharedPreferences, SQLite, ...), or use the bundled zero-setup
  `InMemoryLinkPreviewCache`.

## Table of contents

- [Installation](#installation)
- [Quick start](#quick-start)
- [Fetching multiple URLs](#fetching-multiple-urls)
- [`LinkPreviewBuilder` widget](#linkpreviewbuilder-widget)
- [Structured data (JSON-LD)](#structured-data-json-ld)
- [Image candidates](#image-candidates)
- [URL normalization](#url-normalization)
- [Custom cache](#custom-cache)
- [Configuration reference](#configuration-reference)
- [Error handling](#error-handling)
- [Testing code that uses this package](#testing-code-that-uses-this-package)
- [Additional information](#additional-information)

## Installation

```
flutter pub add link_preview_engine
```

or add it manually to `pubspec.yaml`:

```yaml
dependencies:
  link_preview_engine: ^0.1.0
```

## Quick start

```dart
import 'package:link_preview_engine/link_preview_engine.dart';

final engine = LinkPreviewEngine();

final result = await engine.fetchMetadata('https://example.com/article');

switch (result) {
  case EngineSuccess(:final metadata):
    print(metadata.title);
    print(metadata.displayImageUrl); // never null: falls back to an avatar
    if (metadata.article case final article?) {
      print('By ${article.author}, published ${article.datePublished}');
    }
  case EngineFailure(:final message):
    print('Failed: $message');
}
```

Dispose the engine when you're done with it (closes the underlying HTTP
client):

```dart
await engine.dispose();
```

## Fetching multiple URLs

`fetchMultipleMetadata` processes URLs in batches (default 5 at a time,
with a short delay between batches) so you don't hammer a server when
previewing a whole list of links at once:

```dart
final results = await engine.fetchMultipleMetadata([
  'https://example.com/a',
  'https://example.com/b',
  'https://example.com/c',
]);

for (final result in results) {
  if (result case EngineSuccess(:final metadata)) {
    print(metadata.displayTitle);
  }
}
```

## `LinkPreviewBuilder` widget

`LinkPreviewBuilder` fetches a URL and rebuilds around loading/error/success
state, similar to `FutureBuilder` — but it also re-fetches automatically
when the `url` changes (e.g. when reused inside a `ListView` with a
`ValueKey`). It has no built-in visual style: you always supply `builder`.

```dart
LinkPreviewBuilder(
  url: 'https://example.com/article',
  engine: engine,
  loadingBuilder: (context) => const CircularProgressIndicator(),
  errorBuilder: (context, failure) => Text('Error: ${failure.message}'),
  builder: (context, metadata) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (metadata.displayImageUrl case final image?) Image.network(image),
      Text(metadata.displayTitle),
      Text(metadata.description ?? ''),
    ],
  ),
)
```

`loadingBuilder` defaults to a centered `CircularProgressIndicator`;
`errorBuilder` defaults to an empty `SizedBox` (fails silently) if you don't
supply one. Pass `forceRefresh: true` to bypass the cache on every build
(rarely what you want — usually better to call
`engine.fetchMetadata(url, forceRefresh: true)` yourself in response to a
user action, then feed a fresh `LinkPreviewBuilder` via a new key).

## Structured data (JSON-LD)

Pages that embed `<script type="application/ld+json">` blocks (most
e-commerce, recipe, and news sites do, via schema.org) get parsed into
typed objects on `metadata.structuredData`. Unknown schema.org types (e.g.
`WebSite`, `Organization`, `BreadcrumbList`) aren't dropped — they show up
as `UnknownStructuredData` so you can still inspect the raw JSON.

```dart
for (final data in metadata.structuredData) {
  switch (data) {
    case ProductData(:final name, :final price, :final rating):
      print('$name — \$$price (${rating ?? 'no rating'})');
    case RecipeData(:final name, :final ingredients, :final cookTime):
      print('$name needs ${ingredients.length} ingredients, cooks in $cookTime');
    case ArticleData(:final headline, :final author):
      print('$headline by $author');
    case VideoObjectData(:final name, :final duration):
      print('$name ($duration)');
    case UnknownStructuredData(:final type):
      print('Unhandled schema.org type: $type');
  }
}
```

Or use the convenience getters when you only care about one type:

```dart
final product = metadata.product; // ProductData? — null if the page has none
final article = metadata.article; // ArticleData?
final recipe = metadata.recipe;   // RecipeData?
final video = metadata.video;     // VideoObjectData?
```

Structured data is purely additive: it never overrides `title`,
`description`, `author`, or `publishDate`, which always come from
OpenGraph/Twitter/standard meta tags.

## Image candidates

Besides the single best `imageUrl`, every fetch also returns a ranked
`imageCandidates` list — useful for letting a user pick a different image
(e.g. in a "create a shareable card" flow):

```dart
final candidates = metadata.imageCandidates; // List<String>, best first
```

Candidates are validated (content-type/size checked) and scored on
dimensions, aspect ratio, and how "content-like" the surrounding HTML looks
— logos, icons, favicons, and tracking pixels are filtered out.

## URL normalization

The same normalization the engine uses internally is available standalone:

```dart
UrlValidator.isValid('https://example.com');      // true
UrlValidator.normalize('example.com');             // 'https://example.com'
UrlValidator.normalize(
  'https://example.com/a?utm_source=x&v=123',
); // 'https://example.com/a?v=123' — tracking params stripped, content params kept
```

## Custom cache

By default, `LinkPreviewEngine()` uses a zero-setup, in-memory cache that's
lost when your process exits. To persist across app restarts, implement
`LinkPreviewCache` against whatever storage you already use:

```dart
class MyCache implements LinkPreviewCache {
  @override
  Future<LinkMetadata?> get(String url) async {
    final json = myBox.get(url);
    return json == null ? null : LinkMetadata.fromJson(json);
  }

  @override
  Future<void> set(String url, LinkMetadata metadata) async {
    await myBox.put(url, metadata.toJson());
  }

  @override
  Future<void> clear(String url) async => myBox.delete(url);

  @override
  Future<void> clearAll() async => myBox.clear();
}

final engine = LinkPreviewEngine(cache: MyCache());
```

`LinkMetadata.toJson()`/`fromJson()` round-trip `structuredData` too (a
`type` discriminator is included), so cached entries don't lose their typed
structured data on reload.

There is no TTL parameter on the interface itself — expiry is entirely up
to your implementation (see `InMemoryLinkPreviewCache`'s source for the
simplest possible example: compare `metadata.fetchedAt` against a `Duration`
at read time).

## Configuration reference

All fields on `EngineConfig` are optional and have sensible defaults:

| Field                | Default                          | Purpose                                        |
| --------------------- | --------------------------------- | ----------------------------------------------- |
| `timeout`             | 15s                                | Receive timeout for HTTP requests               |
| `connectTimeout`      | 10s                                | Connect timeout for HTTP requests               |
| `maxRedirects`        | 5                                  | Max redirects to follow when resolving a URL    |
| `followRedirects`     | `true`                             | Whether to follow redirects at all              |
| `validateImages`      | `true`                             | Whether to validate/rank candidate images       |
| `maxImageSize`        | 5 MB                               | Reject images larger than this during validation |
| `allowedImageTypes`   | jpg/jpeg/png/gif/webp              | Accepted image file types                       |
| `defaultHeaders`      | browser-like Accept/Accept-Language/etc. | Sent with every request                  |
| `userAgent`           | a WhatsApp UA string               | Some sites serve richer OG tags to known bots/clients — override freely |
| `cacheDuration`       | 24h                                | Only meaningful if your `LinkPreviewCache` reads it (e.g. `InMemoryLinkPreviewCache`'s `ttl`) |
| `logger`              | `null` (silent)                    | Optional `void Function(String)` for diagnostics, e.g. pass `print` |

```dart
final engine = LinkPreviewEngine(
  config: EngineConfig(
    timeout: const Duration(seconds: 15),
    userAgent: 'MyApp/1.0',
    logger: print,
  ),
);
```

## Error handling

`fetchMetadata`/`fetchMultipleMetadata` never throw — they always return an
`EngineResult`, either `EngineSuccess(metadata)` or `EngineFailure(message,
originalUrl, type, originalError)`. `type` is an `EngineErrorType`:

| Type            | Meaning                                              |
| ---------------- | ----------------------------------------------------- |
| `invalidUrl`     | Failed `UrlValidator.isValid` before any request       |
| `networkError`   | Non-2xx response, connection failure, or cancellation |
| `timeout`        | Connect/send/receive timeout exceeded                |
| `parseError`     | HTML could not be parsed                              |
| `redirectError`  | Redirect resolution failed                             |
| `rateLimited`    | Reserved for future use                                |
| `unknown`        | Anything else                                          |

## Testing code that uses this package

`LinkPreviewEngine`'s constructor accepts an optional `httpClientAdapter`
(a Dio `HttpClientAdapter`), so you can substitute a fake transport in your
own tests without hitting the network:

```dart
final engine = LinkPreviewEngine(
  httpClientAdapter: MyFakeHttpClientAdapter(...),
);
```

See this package's own `test/helpers/fake_http_client_adapter.dart` and
`test/engine/link_preview_engine_test.dart` for a working example.

See `example/` for a runnable demo app.

## Additional information

`LinkMetadata.imageUrl` is `null` when no image was found — it is never
force-filled with a generated placeholder. Use `LinkMetadata.displayImageUrl`
if you'd rather always have something to show (it falls back to a generated
avatar seeded from the title/site name).

Issues and contributions are welcome at the
[GitHub repository](https://github.com/pramek008/link_preview_engine).
Licensed under the [MIT License](LICENSE).
