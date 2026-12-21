import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/scores_config.dart';
import 'competition.dart';
import 'cricket_match.dart';

/// Fetches live cricket scores, scorecards, team fixtures and
/// competition tables from SportScore.
class ScoresService {
  ScoresService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Map<String, String> _headers = {
    'User-Agent': ScoresConfig.userAgent,
    'Accept': 'application/json',
  };

  /// Live, upcoming and recent matches, in the order the API
  /// returns them (live first).
  Future<List<CricketMatch>> fetchMatches({int limit = 50}) async {
    final json = await _getJson(ScoresConfig.matchesUri(limit: limit));
    final matches = json?['matches'];
    if (matches is! List) return const [];
    return matches
        .whereType<Map>()
        .map((e) => CricketMatch.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// One match with its full batting/bowling scorecard.
  Future<MatchDetail> fetchMatchDetail(String slug) async {
    final json = await _getJson(ScoresConfig.matchUri(slug));
    return MatchDetail.fromJson(json ?? const {});
  }

  /// A team's fixtures and recent results.
  Future<TeamPageData> fetchTeam(String slug, {TeamInfo? fallback}) async {
    final json = await _getJson(ScoresConfig.teamUri(slug));
    return TeamPageData.fromJson(json ?? const {}, fallback: fallback);
  }

  /// Points table for a competition. Empty when the API has no
  /// table for it (it 404s for many cricket competitions).
  Future<List<StandingRow>> fetchStandings(String slug) async {
    final json = await _getJson(
      ScoresConfig.standingsUri(slug),
      allowMissing: true,
    );
    if (json == null) return const [];
    return StandingRow.listFromJson(json);
  }

  /// Top run scorers for a competition (empty on 404, as above).
  Future<List<TopScorer>> fetchTopScorers(String slug) async {
    final json = await _getJson(
      ScoresConfig.topScorersUri(slug),
      allowMissing: true,
    );
    if (json == null) return const [];
    return TopScorer.listFromJson(json);
  }

  /// Null only when [allowMissing] and the API said 404 — that
  /// means "no such table", not a broken connection.
  Future<Map<String, dynamic>?> _getJson(
    Uri uri, {
    bool allowMissing = false,
  }) async {
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 404 && allowMissing) return null;
    if (response.statusCode != 200) {
      throw Exception('Scores API returned ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw Exception('Unexpected scores response');
    return Map<String, dynamic>.from(decoded);
  }
}
