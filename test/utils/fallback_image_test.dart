import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/link_preview_engine.dart';

void main() {
  group('FallbackImage.avatarUrl', () {
    test('returns null for null seed text', () {
      expect(FallbackImage.avatarUrl(seedText: null), isNull);
    });

    test('returns null for seed text with no alphanumeric characters', () {
      expect(FallbackImage.avatarUrl(seedText: '!!!'), isNull);
    });

    test('builds a ui-avatars.com URL encoding the cleaned seed text', () {
      final url = FallbackImage.avatarUrl(seedText: 'My Site!');
      expect(url, isNotNull);
      expect(url, startsWith('https://ui-avatars.com/api/'));
      expect(url, contains('name=My%20Site'));
    });
  });
}
