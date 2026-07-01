import 'package:flutter/material.dart';
import 'package:link_preview_engine/link_preview_engine.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'link_preview_engine example',
      home: const PreviewPage(),
    );
  }
}

class PreviewPage extends StatefulWidget {
  const PreviewPage({super.key});

  @override
  State<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends State<PreviewPage> {
  final _engine = LinkPreviewEngine(cache: InMemoryLinkPreviewCache());
  final _controller = TextEditingController(
    text: 'https://flutter.dev',
  );
  String? _url;

  @override
  void dispose() {
    _controller.dispose();
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('link_preview_engine example')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      labelText: 'URL',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () =>
                      setState(() => _url = _controller.text.trim()),
                  child: const Text('Fetch'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _url == null
                  ? const Center(child: Text('Enter a URL and press Fetch'))
                  : SingleChildScrollView(
                      child: LinkPreviewBuilder(
                        key: ValueKey(_url),
                        url: _url!,
                        engine: _engine,
                        loadingBuilder: (context) =>
                            const Center(child: CircularProgressIndicator()),
                        errorBuilder: (context, failure) => Center(
                          child: Text(
                            'Failed to load preview: ${failure.message}',
                          ),
                        ),
                        builder: (context, metadata) =>
                            _PreviewResult(metadata: metadata),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewResult extends StatelessWidget {
  final LinkMetadata metadata;

  const _PreviewResult({required this.metadata});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (metadata.displayImageUrl case final image?)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(image, height: 180, fit: BoxFit.cover),
          ),
        const SizedBox(height: 12),
        Text(
          metadata.displayTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(metadata.description ?? ''),
        const SizedBox(height: 4),
        Text(
          metadata.displayUrl,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (metadata.structuredData.isNotEmpty) ...[
          const Divider(height: 32),
          Text(
            'Structured data',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final data in metadata.structuredData)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_describe(data)),
            ),
        ],
      ],
    );
  }

  String _describe(StructuredData data) {
    return switch (data) {
      ArticleData(:final headline, :final author) =>
        'Article: ${headline ?? '(no headline)'} — by ${author ?? 'unknown'}',
      ProductData(:final name, :final price, :final currency) =>
        'Product: ${name ?? '(no name)'} — ${price ?? '?'} ${currency ?? ''}',
      RecipeData(:final name, :final ingredients) =>
        'Recipe: ${name ?? '(no name)'} — ${ingredients.length} ingredients',
      VideoObjectData(:final name, :final duration) =>
        'Video: ${name ?? '(no name)'} — ${duration ?? 'unknown duration'}',
      UnknownStructuredData(:final type) => 'Unhandled type: $type',
    };
  }
}
