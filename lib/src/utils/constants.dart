class EngineConstants {
  static const String defaultTitle = 'Untitled';
  static const String defaultDescription = 'No description available';
  static const String defaultImage = '';

  static const List<String> metaTitleTags = [
    'og:title',
    'twitter:title',
    'title',
  ];

  static const List<String> metaDescriptionTags = [
    'og:description',
    'twitter:description',
    'description',
  ];

  static const List<String> metaImageTags = [
    'og:image',
    'og:image:url',
    'twitter:image',
    'twitter:image:src',
  ];

  static const List<String> metaSiteNameTags = [
    'og:site_name',
    'twitter:site',
    'application-name',
  ];

  static const List<String> metaAuthorTags = [
    'author',
    'og:author',
    'twitter:creator',
    'article:author',
  ];

  static const List<String> metaPublishDateTags = [
    'article:published_time',
    'og:published_time',
    'date',
    'publish_date',
  ];

  static const List<String> metaModifiedDateTags = [
    'article:modified_time',
    'og:modified_time',
    'lastmod',
    'last_modified',
    'modified_date',
  ];

  static const List<String> keywordsTags = ['keywords', 'news_keywords'];
}
