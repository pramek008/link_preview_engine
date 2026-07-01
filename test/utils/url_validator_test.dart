import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/link_preview_engine.dart';

void main() {
  group('UrlValidator.isValid', () {
    test('accepts http/https URLs', () {
      expect(UrlValidator.isValid('https://example.com'), isTrue);
      expect(UrlValidator.isValid('http://example.com/path'), isTrue);
    });

    test('rejects invalid URLs', () {
      expect(UrlValidator.isValid('not a url'), isFalse);
      expect(UrlValidator.isValid('ftp://example.com'), isFalse);
      expect(UrlValidator.isValid(''), isFalse);
    });
  });

  group('UrlValidator.normalize', () {
    test('adds https:// scheme when missing', () {
      expect(UrlValidator.normalize('example.com'), 'https://example.com');
    });

    test('strips utm_* tracking params', () {
      final result = UrlValidator.normalize(
        'https://example.com/article?utm_source=x&utm_medium=y&utm_campaign=z',
      );
      expect(result, 'https://example.com/article');
    });

    test('strips fbclid, gclid, igshid, mc_cid', () {
      final result = UrlValidator.normalize(
        'https://example.com?fbclid=1&gclid=2&igshid=3&mc_cid=4',
      );
      expect(result, 'https://example.com');
    });

    test('preserves content-identifying params like YouTube v=', () {
      final result = UrlValidator.normalize(
        'https://youtube.com/watch?v=abc123&utm_source=share',
      );
      expect(result, 'https://youtube.com/watch?v=abc123');
    });

    test('throws InvalidUrlException for unparseable input', () {
      expect(
        () => UrlValidator.normalize('https://example.com:abc'),
        throwsA(isA<InvalidUrlException>()),
      );
    });
  });
}
