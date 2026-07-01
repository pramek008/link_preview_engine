import 'package:flutter_test/flutter_test.dart';
import 'package:link_preview_engine/link_preview_engine.dart';
import 'package:link_preview_engine/src/services/structured_data_parser.dart';

void main() {
  group('StructuredDataParser.parseAll', () {
    test('parses an Article block', () {
      final result = StructuredDataParser.parseAll([
        '''
        {
          "@context": "https://schema.org",
          "@type": "Article",
          "headline": "Hello World",
          "author": {"@type": "Person", "name": "Jane Doe"},
          "datePublished": "2024-01-01T00:00:00Z"
        }
        ''',
      ]);

      expect(result, hasLength(1));
      final article = result.single as ArticleData;
      expect(article.headline, 'Hello World');
      expect(article.author, 'Jane Doe');
      expect(article.datePublished, DateTime.parse('2024-01-01T00:00:00Z'));
    });

    test('parses a Product block with nested offers/aggregateRating', () {
      final result = StructuredDataParser.parseAll([
        '''
        {
          "@type": "Product",
          "name": "Widget",
          "offers": {"price": "19.99", "priceCurrency": "USD"},
          "aggregateRating": {"ratingValue": "4.5", "reviewCount": "120"}
        }
        ''',
      ]);

      final product = result.single as ProductData;
      expect(product.name, 'Widget');
      expect(product.price, 19.99);
      expect(product.currency, 'USD');
      expect(product.rating, 4.5);
      expect(product.ratingCount, 120);
    });

    test('parses a Recipe block with ISO-8601 durations', () {
      final result = StructuredDataParser.parseAll([
        '''
        {
          "@type": "Recipe",
          "name": "Pancakes",
          "recipeIngredient": ["Flour", "Milk", "Eggs"],
          "cookTime": "PT30M",
          "prepTime": "PT1M33S"
        }
        ''',
      ]);

      final recipe = result.single as RecipeData;
      expect(recipe.name, 'Pancakes');
      expect(recipe.ingredients, ['Flour', 'Milk', 'Eggs']);
      expect(recipe.cookTime, const Duration(minutes: 30));
      expect(recipe.prepTime, const Duration(minutes: 1, seconds: 33));
    });

    test('parses a VideoObject block', () {
      final result = StructuredDataParser.parseAll([
        '''
        {
          "@type": "VideoObject",
          "name": "My Video",
          "duration": "PT1H2M3S",
          "thumbnailUrl": "https://example.com/thumb.jpg"
        }
        ''',
      ]);

      final video = result.single as VideoObjectData;
      expect(video.name, 'My Video');
      expect(video.duration, const Duration(hours: 1, minutes: 2, seconds: 3));
      expect(video.thumbnailUrl, 'https://example.com/thumb.jpg');
    });

    test('unwraps @graph wrapper (WordPress/Yoast pattern)', () {
      final result = StructuredDataParser.parseAll([
        '''
        {
          "@context": "https://schema.org",
          "@graph": [
            {"@type": "WebSite", "name": "Example"},
            {"@type": "Article", "headline": "In the graph"}
          ]
        }
        ''',
      ]);

      expect(result, hasLength(2));
      expect(result.whereType<ArticleData>().single.headline, 'In the graph');
      expect(result.whereType<UnknownStructuredData>().single.type, 'WebSite');
    });

    test('handles @type as an array, using the first entry', () {
      final result = StructuredDataParser.parseAll([
        '{"@type": ["Article", "Thing"], "headline": "Multi-typed"}',
      ]);

      expect(result.single, isA<ArticleData>());
    });

    test('handles top-level JSON array of objects', () {
      final result = StructuredDataParser.parseAll([
        '[{"@type": "Article", "headline": "A"}, {"@type": "Product", "name": "B"}]',
      ]);

      expect(result, hasLength(2));
    });

    test('skips malformed JSON-LD blocks without throwing', () {
      final result = StructuredDataParser.parseAll([
        '{not valid json',
        '{"@type": "Article", "headline": "Valid one"}',
      ]);

      expect(result, hasLength(1));
      expect((result.single as ArticleData).headline, 'Valid one');
    });

    test('wraps unrecognized @type as UnknownStructuredData', () {
      final result = StructuredDataParser.parseAll([
        '{"@type": "BreadcrumbList", "itemListElement": []}',
      ]);

      final unknown = result.single as UnknownStructuredData;
      expect(unknown.type, 'BreadcrumbList');
      expect(unknown.raw['itemListElement'], isEmpty);
    });
  });
}
