import 'package:flutter/material.dart';

import '../engine/link_preview_engine.dart';
import '../models/engine_result.dart';
import '../models/link_metadata.dart';

/// Fetches [url] via [engine] and rebuilds around loading/error/success
/// state — similar in spirit to [FutureBuilder], but specialized for
/// [LinkPreviewEngine] and re-fetching automatically when [url] changes.
///
/// Deliberately unopinionated about layout: [loadingBuilder] and
/// [errorBuilder] have sensible defaults, but there is no built-in "card"
/// look. Missing-image handling (e.g. falling back to
/// `LinkMetadata.displayImageUrl`) is left to [builder], since this widget
/// has no default presentation to compose it into.
class LinkPreviewBuilder extends StatefulWidget {
  final String url;
  final LinkPreviewEngine engine;
  final bool forceRefresh;
  final WidgetBuilder? loadingBuilder;
  final Widget Function(BuildContext context, EngineFailure failure)?
  errorBuilder;
  final Widget Function(BuildContext context, LinkMetadata metadata) builder;

  const LinkPreviewBuilder({
    super.key,
    required this.url,
    required this.engine,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
    this.forceRefresh = false,
  });

  @override
  State<LinkPreviewBuilder> createState() => _LinkPreviewBuilderState();
}

class _LinkPreviewBuilderState extends State<LinkPreviewBuilder> {
  late Future<EngineResult> _future;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(covariant LinkPreviewBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.engine != widget.engine) {
      _fetch();
    }
  }

  void _fetch() {
    _future = widget.engine.fetchMetadata(
      widget.url,
      forceRefresh: widget.forceRefresh,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<EngineResult>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return widget.loadingBuilder?.call(context) ??
              const Center(child: CircularProgressIndicator());
        }

        final result = snapshot.data;
        if (result is EngineSuccess) {
          return widget.builder(context, result.metadata);
        }

        final failure = result is EngineFailure
            ? result
            : EngineFailure(
                message: snapshot.error?.toString() ?? 'Unknown error',
                originalUrl: widget.url,
                type: EngineErrorType.unknown,
                originalError: snapshot.error,
              );

        return widget.errorBuilder?.call(context, failure) ??
            const SizedBox.shrink();
      },
    );
  }
}
