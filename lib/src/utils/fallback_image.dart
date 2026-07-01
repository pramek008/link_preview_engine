/// Generates a placeholder image URL for links that have no usable image.
///
/// Not applied automatically by [LinkPreviewEngine] — `LinkMetadata.imageUrl`
/// stays `null` when no image was found, so callers can decide for
/// themselves whether/how to show a fallback. Use [avatarUrl] directly, or
/// read `LinkMetadata.displayImageUrl` for a ready-made fallback.
class FallbackImage {
  const FallbackImage._();

  /// Builds a ui-avatars.com URL rendering the initials/text of [seedText].
  ///
  /// Returns `null` if [seedText] has no usable characters after cleaning.
  static String? avatarUrl({required String? seedText}) {
    if (seedText == null) return null;

    final cleanText = seedText.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '').trim();
    if (cleanText.isEmpty) return null;

    return 'https://ui-avatars.com/api/'
        '?name=${Uri.encodeComponent(cleanText)}'
        '&size=400'
        '&background=6366f1'
        '&color=ffffff'
        '&font-size=0.4'
        '&format=png';
  }
}
