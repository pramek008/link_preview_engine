import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/link_preview_engine.dart';

import '../helpers/fake_http_client_adapter.dart';

void main() {
  const articleHtml = '''
    <html><head>
      <meta property="og:title" content="Widget Test Article">
    </head></html>
  ''';

  LinkPreviewEngine buildEngine(FakeHttpClientAdapter adapter) {
    return LinkPreviewEngine(
      config: const EngineConfig(validateImages: false),
      httpClientAdapter: adapter,
    );
  }

  testWidgets('shows loadingBuilder before the fetch resolves', (
    tester,
  ) async {
    final adapter = FakeHttpClientAdapter((options) => (200, articleHtml));
    final engine = buildEngine(adapter);

    await tester.pumpWidget(
      MaterialApp(
        home: LinkPreviewBuilder(
          url: 'https://example.com/article',
          engine: engine,
          loadingBuilder: (context) => const Text('loading...'),
          builder: (context, metadata) => Text(metadata.title ?? ''),
        ),
      ),
    );

    expect(find.text('loading...'), findsOneWidget);

    // Let the pending fetch finish so no timers remain when the test ends.
    await tester.pumpAndSettle();
  });

  testWidgets('shows builder with fetched metadata on success', (
    tester,
  ) async {
    final adapter = FakeHttpClientAdapter((options) => (200, articleHtml));
    final engine = buildEngine(adapter);

    await tester.pumpWidget(
      MaterialApp(
        home: LinkPreviewBuilder(
          url: 'https://example.com/article',
          engine: engine,
          builder: (context, metadata) => Text(metadata.title ?? ''),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Widget Test Article'), findsOneWidget);
  });

  testWidgets('shows errorBuilder on failure', (tester) async {
    final adapter = FakeHttpClientAdapter((options) => (500, ''));
    final engine = buildEngine(adapter);

    await tester.pumpWidget(
      MaterialApp(
        home: LinkPreviewBuilder(
          url: 'https://example.com/broken',
          engine: engine,
          errorBuilder: (context, failure) => Text('error: ${failure.type}'),
          builder: (context, metadata) => const Text('unexpected success'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('error: ${EngineErrorType.networkError}'), findsOneWidget);
  });

  testWidgets('re-fetches when the url changes', (tester) async {
    final adapter = FakeHttpClientAdapter((options) {
      final path = options.uri.path;
      if (path == '/a') return (200, '<html><head><title>A</title></head></html>');
      return (200, '<html><head><title>B</title></head></html>');
    });
    final engine = buildEngine(adapter);

    Widget host(String url) => MaterialApp(
      home: LinkPreviewBuilder(
        url: url,
        engine: engine,
        builder: (context, metadata) => Text(metadata.title ?? ''),
      ),
    );

    await tester.pumpWidget(host('https://example.com/a'));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);

    await tester.pumpWidget(host('https://example.com/b'));
    await tester.pumpAndSettle();
    expect(find.text('B'), findsOneWidget);
  });
}
