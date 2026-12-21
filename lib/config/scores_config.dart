/// Live scores come from the free SportScore public API (no key).
/// Everything scores-related lives here so the source can be swapped
/// in one place, same as the stream playlists.
class ScoresConfig {
  ScoresConfig._();

  static const String baseUrl = 'https://sportscore.com';

  /// Live + recent cricket matches.
  static Uri matchesUri({int limit = 50}) =>
      Uri.parse('$baseUrl/api/widget/matches/?sport=cricket&limit=$limit');

  /// One match with its full scorecard.
  static Uri matchUri(String slug) => Uri.parse(
    '$baseUrl/api/widget/match/?sport=cricket&slug=${Uri.encodeComponent(slug)}',
  );

  /// A team's fixtures and recent results.
  static Uri teamUri(String slug, {int limit = 20}) => Uri.parse(
    '$baseUrl/api/widget/team/?sport=cricket'
    '&slug=${Uri.encodeComponent(slug)}&limit=$limit',
  );

  /// A competition's points table. The API answers 404 for many
  /// cricket competitions; the app shows an empty state then.
  static Uri standingsUri(String slug) => Uri.parse(
    '$baseUrl/api/widget/standings/?sport=cricket'
    '&slug=${Uri.encodeComponent(slug)}',
  );

  /// A competition's top run scorers (same 404 caveat).
  static Uri topScorersUri(String slug) => Uri.parse(
    '$baseUrl/api/widget/topscorers/?sport=cricket'
    '&slug=${Uri.encodeComponent(slug)}',
  );

  /// A normal browser-like user-agent; the API sits behind Cloudflare.
  static const String userAgent =
      'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36';

  /// How often live scores refresh. The free tier caches at the edge
  /// for about a minute, so 45 seconds stays well inside the limit.
  static const Duration refreshInterval = Duration(seconds: 45);

  /// Required by the API terms — shown in the Matches tab footer.
  static const String attribution = 'Powered by SportScore';
}
