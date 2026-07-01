## 0.1.0

Initial release.

- OpenGraph, Twitter Card, and standard meta tag extraction with priority
  fallback (OG > Twitter > standard > document `<title>`).
- Intelligent, multi-factor content-image ranking (keyword, dimension,
  aspect-ratio, DOM-position, and parent-element scoring) with a ranked
  `imageCandidates` list for building an image picker.
- URL normalization: scheme insertion and stripping of 25+ tracking-only
  query params (`utm_*`, `fbclid`, `gclid`, `igshid`, `mc_cid`, etc.) while
  preserving content-identifying params.
- Typed JSON-LD/schema.org structured data (`ArticleData`, `ProductData`,
  `RecipeData`, `VideoObjectData`, with `UnknownStructuredData` for anything
  else), including `@graph` unwrapping and ISO-8601 duration parsing.
- Pluggable `LinkPreviewCache` interface with a zero-setup
  `InMemoryLinkPreviewCache` default.
- `LinkPreviewBuilder` widget for FutureBuilder-style loading/error/success
  state management, without imposing a fixed visual style.
