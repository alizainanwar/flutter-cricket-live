/// One cricket match from the scores API, plus the scorecard models
/// used on the match detail screen.
///
/// Parsing is defensive on purpose: the API sometimes sends numbers
/// as strings, scores as null (match not started) and extras either
/// as a number or a small object. Everything display-ready is kept
/// as a string so the UI never has to guess.
class CricketMatch {
  const CricketMatch({
    required this.home,
    required this.away,
    this.slug,
    this.homeLogo,
    this.awayLogo,
    this.homeScore,
    this.awayScore,
    this.status = '',
    this.statusText = '',
    this.time,
    this.competition = '',
    this.competitionLogo,
    this.homeSlug,
    this.awaySlug,
    this.competitionSlug,
    this.country = '',
    this.countryLogo,
  });

  /// Slug used to fetch the full scorecard. May be missing on some
  /// entries; the detail screen then just shows the match summary.
  final String? slug;
  final String home;
  final String away;
  final String? homeLogo;
  final String? awayLogo;

  /// e.g. "330/4", or null before the team has batted.
  final String? homeScore;
  final String? awayScore;

  /// 'live', 'finished' or 'upcoming'.
  final String status;

  /// Human line from the API, e.g. "Pakistan need 42 off 30 balls".
  final String statusText;
  final DateTime? time;
  final String competition;
  final String? competitionLogo;
  final String? homeSlug;
  final String? awaySlug;
  final String? competitionSlug;
  final String country;
  final String? countryLogo;

  bool get isLive => status.toLowerCase() == 'live';
  bool get isFinished => status.toLowerCase() == 'finished';
  bool get isUpcoming => !isLive && !isFinished;

  /// Status line worth showing; the API also sends generic values
  /// like "Abnormal" / "Finished" that add nothing next to the pill.
  String get displayStatusText {
    const generic = {'abnormal', 'finished', 'not started', 'upcoming'};
    return generic.contains(statusText.trim().toLowerCase()) ? '' : statusText;
  }

  factory CricketMatch.fromJson(Map<String, dynamic> json) {
    return CricketMatch(
      slug:
          _text(json['slug'] ?? json['match_slug']) ??
          _slugFromUrl(_text(json['url'])),
      home: _text(json['home']) ?? 'Home',
      away: _text(json['away']) ?? 'Away',
      homeLogo: _text(json['home_logo']),
      awayLogo: _text(json['away_logo']),
      homeScore: _text(json['home_score']),
      awayScore: _text(json['away_score']),
      status: _text(json['status']) ?? '',
      statusText: _text(json['status_text']) ?? '',
      time: DateTime.tryParse(_text(json['time']) ?? '')?.toLocal(),
      competition: _text(json['competition']) ?? '',
      competitionLogo: _text(json['competition_logo']),
      homeSlug: _text(json['home_slug']),
      awaySlug: _text(json['away_slug']),
      competitionSlug: _text(json['competition_slug']),
      country: _text(json['country']) ?? '',
      countryLogo: _text(json['country_logo']),
    );
  }
}

/// A match plus everything the detail endpoint gives for it:
/// per-innings summary, over-by-over data, and a full batting /
/// bowling scorecard on the matches where the API provides one.
class MatchDetail {
  const MatchDetail({
    required this.match,
    this.innings = const [],
    this.summary = const [],
    this.overs = const [],
  });

  final CricketMatch match;

  /// Full scorecard innings (only some matches carry these).
  final List<Innings> innings;

  /// Runs/wickets/overs per side, in batting order.
  final List<InningsSummary> summary;

  /// Over-by-over runs and balls, in batting order.
  final List<InningsOvers> overs;

  /// The detail endpoint returns the match object with a scorecard
  /// attached; accept the few nestings it has used so a small API
  /// change does not blank the screen.
  factory MatchDetail.fromJson(Map<String, dynamic> json) {
    final matchJson = json['match'] is Map
        ? Map<String, dynamic>.from(json['match'] as Map)
        : json;
    final scorecard = json['scorecard'] is Map
        ? Map<String, dynamic>.from(json['scorecard'] as Map)
        : matchJson['scorecard'] is Map
        ? Map<String, dynamic>.from(matchJson['scorecard'] as Map)
        : null;
    final rawInnings =
        scorecard?['innings'] ?? json['innings'] ?? matchJson['innings'];
    final match = CricketMatch.fromJson(matchJson);
    final overs = _parseOvers(matchJson, match);
    return MatchDetail(
      match: match,
      innings: rawInnings is List
          ? rawInnings
                .whereType<Map>()
                .map((e) => Innings.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      summary: _parseSummary(matchJson, match, overs),
      overs: overs,
    );
  }
}

/// One side's innings total: "228/8 (50 ov)".
class InningsSummary {
  const InningsSummary({
    required this.team,
    this.runs,
    this.wickets,
    this.overs,
  });

  final String team;
  final String? runs;
  final String? wickets;
  final String? overs;

  String get scoreText {
    if (runs == null) return '—';
    return wickets == null ? runs! : '$runs/$wickets';
  }
}

/// Over-by-over data for one innings.
class InningsOvers {
  const InningsOvers({required this.team, this.overs = const []});

  final String team;
  final List<OverDetail> overs;

  int get totalRuns => overs.fold(0, (sum, over) => sum + over.runs);

  int get bestOverRuns =>
      overs.fold(0, (best, over) => over.runs > best ? over.runs : best);
}

class OverDetail {
  const OverDetail({
    required this.over,
    required this.runs,
    this.balls = const [],
  });

  /// 1-based over number.
  final int over;
  final int runs;

  /// Ball labels like "1", "4", "W", "WD" — empty when the API
  /// only sent runs per over.
  final List<String> balls;
}

String _teamName(CricketMatch match, Object? side) =>
    side?.toString() == 'away' ? match.away : match.home;

List<InningsSummary> _parseSummary(
  Map<String, dynamic> matchJson,
  CricketMatch match,
  List<InningsOvers> overs,
) {
  final cricket = matchJson['cricket'];
  if (cricket is! Map) return const [];
  InningsSummary? side(String key) {
    final raw = cricket[key];
    if (raw is! Map) return null;
    final runs = _text(raw['runs']);
    if (runs == null) return null;
    return InningsSummary(
      team: _teamName(match, key),
      runs: runs,
      wickets: _text(raw['wickets']),
      overs: _text(raw['overs']),
    );
  }

  final home = side('home');
  final away = side('away');
  final byTeam = {
    if (home != null) home.team: home,
    if (away != null) away.team: away,
  };
  // Batting order first (from the over data), then any side left.
  final ordered = <InningsSummary>[];
  for (final innings in overs) {
    final summary = byTeam.remove(innings.team);
    if (summary != null) ordered.add(summary);
  }
  ordered.addAll(byTeam.values);
  return ordered;
}

List<InningsOvers> _parseOvers(
  Map<String, dynamic> matchJson,
  CricketMatch match,
) {
  // Commentary carries balls as well as runs; manhattan is the
  // runs-per-over fallback.
  for (final key in ['cricket_commentary', 'cricket_manhattan']) {
    final raw = matchJson[key];
    if (raw is! Map || raw['innings'] is! List) continue;
    final result = <InningsOvers>[];
    for (final entry in (raw['innings'] as List).whereType<Map>()) {
      final overs = <OverDetail>[];
      final rawOvers = entry['overs'];
      if (rawOvers is List) {
        for (final rawOver in rawOvers.whereType<Map>()) {
          overs.add(
            OverDetail(
              over: _int(rawOver['over']) ?? overs.length + 1,
              runs: _int(rawOver['runs']) ?? 0,
              balls: _ballLabels(rawOver['balls']),
            ),
          );
        }
      }
      if (overs.isNotEmpty) {
        result.add(
          InningsOvers(team: _teamName(match, entry['team']), overs: overs),
        );
      }
    }
    if (result.isNotEmpty) return result;
  }
  return const [];
}

List<String> _ballLabels(Object? raw) {
  if (raw is! List) return const [];
  return raw.whereType<Map>().map((ball) {
    final extra = _text(ball['extra']) ?? '';
    final runs = _int(ball['runs']) ?? 0;
    if (extra.isNotEmpty) return runs > 0 ? '$runs$extra' : extra;
    return '$runs';
  }).toList();
}

int? _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

/// "/cricket/match/pakistan-vs-india/" -> "pakistan-vs-india".
String? _slugFromUrl(String? url) {
  if (url == null) return null;
  final parts = url.split('/').where((p) => p.isNotEmpty).toList();
  return parts.isEmpty ? null : parts.last;
}

class Innings {
  const Innings({
    required this.title,
    this.runs,
    this.balls,
    this.extras,
    this.batting = const [],
    this.bowling = const [],
  });

  /// e.g. "Pakistan innings" or "1st innings".
  final String title;

  /// Team total runs / balls faced, when the API sends them.
  final String? runs;
  final String? balls;

  /// Extras as display text, e.g. "12" or "12 (b 1, lb 4, w 7)".
  final String? extras;
  final List<BattingEntry> batting;
  final List<BowlingEntry> bowling;

  String get totalText {
    if (runs == null) return '';
    return balls == null ? runs! : '$runs ($balls balls)';
  }

  factory Innings.fromJson(Map<String, dynamic> json) {
    return Innings(
      title:
          _text(json['inning'] ?? json['title'] ?? json['team']) ?? 'Innings',
      runs: _text(json['batting_runs'] ?? json['runs'] ?? json['total']),
      balls: _text(json['batting_balls'] ?? json['balls'] ?? json['overs']),
      extras: _extrasText(json['extras']),
      batting: _entries(json['batting'], BattingEntry.fromJson),
      bowling: _entries(json['bowling'], BowlingEntry.fromJson),
    );
  }
}

class BattingEntry {
  const BattingEntry({
    required this.name,
    this.runs = '-',
    this.balls = '-',
    this.fours = '-',
    this.sixes = '-',
    this.strikeRate = '-',
    this.dismissal = '',
    this.isOut = false,
  });

  final String name;
  final String runs;
  final String balls;
  final String fours;
  final String sixes;
  final String strikeRate;

  /// e.g. "c Smith b Jones", or "not out" / "yet to bat".
  final String dismissal;
  final bool isOut;

  factory BattingEntry.fromJson(Map<String, dynamic> json) {
    final dismissal = _text(json['dismissal']) ?? '';
    final out = json['out'];
    return BattingEntry(
      name: _text(json['name']) ?? '',
      runs: _text(json['runs']) ?? '-',
      balls: _text(json['balls']) ?? '-',
      fours: _text(json['fours']) ?? '-',
      sixes: _text(json['sixes']) ?? '-',
      strikeRate: _text(json['sr'] ?? json['strike_rate']) ?? '-',
      dismissal: dismissal,
      isOut: out is bool
          ? out
          : (out?.toString().toLowerCase() == 'true' ||
                (dismissal.isNotEmpty &&
                    !dismissal.toLowerCase().contains('not out'))),
    );
  }
}

class BowlingEntry {
  const BowlingEntry({
    required this.name,
    this.overs = '-',
    this.maidens = '-',
    this.runs = '-',
    this.wickets = '-',
    this.economy = '-',
  });

  final String name;
  final String overs;
  final String maidens;
  final String runs;
  final String wickets;
  final String economy;

  factory BowlingEntry.fromJson(Map<String, dynamic> json) {
    return BowlingEntry(
      name: _text(json['name']) ?? '',
      overs: _text(json['overs']) ?? '-',
      maidens: _text(json['maidens']) ?? '-',
      runs: _text(json['runs'] ?? json['runs_conceded']) ?? '-',
      wickets: _text(json['wickets']) ?? '-',
      economy: _text(json['economy'] ?? json['econ'] ?? json['er']) ?? '-',
    );
  }
}

List<T> _entries<T>(Object? raw, T Function(Map<String, dynamic>) fromJson) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map((e) => fromJson(Map<String, dynamic>.from(e)))
      .toList();
}

/// Display text for a JSON value that may be a string, number or
/// null. Empty strings count as missing.
String? _text(Object? value) {
  if (value == null) return null;
  if (value is double && value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

String? _extrasText(Object? value) {
  if (value is Map) {
    final total = _text(value['total'] ?? value['runs']);
    final parts = <String>[
      if (_text(value['byes'] ?? value['b']) != null)
        'b ${_text(value['byes'] ?? value['b'])}',
      if (_text(value['leg_byes'] ?? value['lb']) != null)
        'lb ${_text(value['leg_byes'] ?? value['lb'])}',
      if (_text(value['wides'] ?? value['w']) != null)
        'w ${_text(value['wides'] ?? value['w'])}',
      if (_text(value['no_balls'] ?? value['nb']) != null)
        'nb ${_text(value['no_balls'] ?? value['nb'])}',
    ];
    if (total == null && parts.isEmpty) return null;
    if (parts.isEmpty) return total;
    return '${total ?? ''} (${parts.join(', ')})'.trim();
  }
  return _text(value);
}
