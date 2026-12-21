import 'cricket_match.dart';

/// Models for the competition and team screens: points table,
/// top scorers and a team's fixtures.
///
/// Parsing is defensive like the match models: the scores API is
/// not consistent about key names or number-vs-string values, and
/// the standings / top-scorers endpoints answer 404 for plenty of
/// cricket competitions, which the service turns into empty lists.
class TeamInfo {
  const TeamInfo({required this.name, this.slug, this.logo, this.country = ''});

  final String name;
  final String? slug;
  final String? logo;
  final String country;

  bool get canOpen => slug != null && slug!.isNotEmpty;

  factory TeamInfo.fromJson(Map<String, dynamic> json) {
    return TeamInfo(
      name: _text(json['name'] ?? json['team']) ?? 'Team',
      slug: _text(json['slug'] ?? json['team_slug']),
      logo: _text(json['logo'] ?? json['team_logo']),
      country: _text(json['country']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'slug': slug,
    'logo': logo,
    'country': country,
  };

  @override
  bool operator ==(Object other) =>
      other is TeamInfo && other.slug != null && other.slug == slug;

  @override
  int get hashCode => slug.hashCode;
}

/// What the team screen needs to open: who, plus what we already
/// know so the header renders before the fetch lands.
class TeamArgs {
  const TeamArgs(this.team);
  final TeamInfo team;
}

/// What the competition screen needs to open.
class CompetitionArgs {
  const CompetitionArgs({required this.name, required this.slug, this.logo});

  final String name;
  final String slug;
  final String? logo;
}

/// One row of a points table.
class StandingRow {
  const StandingRow({
    required this.position,
    required this.team,
    this.played = '-',
    this.won = '-',
    this.lost = '-',
    this.points = '-',
    this.netRunRate,
  });

  final int position;
  final TeamInfo team;
  final String played;
  final String won;
  final String lost;
  final String points;
  final String? netRunRate;

  factory StandingRow.fromJson(Map<String, dynamic> json, int index) {
    return StandingRow(
      position:
          int.tryParse(
            _text(json['position'] ?? json['rank'] ?? json['pos']) ?? '',
          ) ??
          index + 1,
      team: _teamFrom(json),
      played: _text(json['played'] ?? json['matches'] ?? json['p']) ?? '-',
      won: _text(json['won'] ?? json['wins'] ?? json['w']) ?? '-',
      lost: _text(json['lost'] ?? json['losses'] ?? json['l']) ?? '-',
      points: _text(json['points'] ?? json['pts']) ?? '-',
      netRunRate: _text(
        json['net_run_rate'] ?? json['nrr'] ?? json['netRunRate'],
      ),
    );
  }

  /// Rows from whichever nesting the endpoint used: a flat list,
  /// or groups (e.g. Group A / Group B) each with their own list.
  static List<StandingRow> listFromJson(Map<String, dynamic> json) {
    final rows = <StandingRow>[];
    void addAll(Object? raw) {
      if (raw is! List) return;
      for (final entry in raw.whereType<Map>()) {
        rows.add(
          StandingRow.fromJson(Map<String, dynamic>.from(entry), rows.length),
        );
      }
    }

    addAll(json['standings'] ?? json['table'] ?? json['rows']);
    final groups = json['groups'];
    if (rows.isEmpty && groups is List) {
      for (final group in groups.whereType<Map>()) {
        addAll(group['standings'] ?? group['table'] ?? group['rows']);
      }
    }
    rows.sort((a, b) => a.position.compareTo(b.position));
    return rows;
  }
}

/// One player in a competition's top run-scorers list.
class TopScorer {
  const TopScorer({
    required this.rank,
    required this.name,
    this.team,
    this.runs = '-',
    this.matches,
    this.average,
    this.strikeRate,
    this.hundreds,
    this.fifties,
  });

  final int rank;
  final String name;
  final TeamInfo? team;
  final String runs;
  final String? matches;
  final String? average;
  final String? strikeRate;
  final String? hundreds;
  final String? fifties;

  /// "12 matches · Avg 48.2 · SR 131.4" — only the parts we have.
  String get detailLine {
    final parts = <String>[
      if (team != null && team!.name.isNotEmpty) team!.name,
      if (matches != null) '$matches matches',
      if (average != null) 'Avg $average',
      if (strikeRate != null) 'SR $strikeRate',
      if (hundreds != null) '$hundreds x 100',
      if (fifties != null) '$fifties x 50',
    ];
    return parts.join(' · ');
  }

  factory TopScorer.fromJson(Map<String, dynamic> json, int index) {
    final player = json['player'];
    final name =
        _text(json['name']) ??
        (player is Map ? _text(player['name']) : _text(player)) ??
        'Player';
    final hasTeam =
        json['team'] != null ||
        json['team_name'] != null ||
        json['team_slug'] != null;
    return TopScorer(
      rank:
          int.tryParse(_text(json['rank'] ?? json['position']) ?? '') ??
          index + 1,
      name: name,
      team: hasTeam ? _teamFrom(json) : null,
      runs: _text(json['runs'] ?? json['score'] ?? json['total']) ?? '-',
      matches: _text(json['matches'] ?? json['played']),
      average: _text(json['average'] ?? json['avg']),
      strikeRate: _text(json['strike_rate'] ?? json['sr']),
      hundreds: _text(json['hundreds'] ?? json['100s']),
      fifties: _text(json['fifties'] ?? json['50s']),
    );
  }

  static List<TopScorer> listFromJson(Map<String, dynamic> json) {
    final raw =
        json['topscorers'] ??
        json['top_scorers'] ??
        json['scorers'] ??
        json['players'];
    if (raw is! List) return const [];
    return [
      for (var i = 0; i < raw.length; i++)
        if (raw[i] is Map)
          TopScorer.fromJson(Map<String, dynamic>.from(raw[i] as Map), i),
    ];
  }
}

/// A team page: the team, its fixtures/results and squad names
/// when the API sends them (often empty for cricket).
class TeamPageData {
  const TeamPageData({
    required this.team,
    this.matches = const [],
    this.squad = const [],
  });

  final TeamInfo team;
  final List<CricketMatch> matches;
  final List<String> squad;

  List<CricketMatch> get liveMatches => matches.where((m) => m.isLive).toList();

  /// Soonest first, stale "upcoming" entries dropped (same rule
  /// as the Matches tab).
  List<CricketMatch> get upcomingMatches {
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    final list = matches
        .where(
          (m) => m.isUpcoming && (m.time == null || m.time!.isAfter(cutoff)),
        )
        .toList();
    list.sort((a, b) {
      if (a.time == null) return 1;
      if (b.time == null) return -1;
      return a.time!.compareTo(b.time!);
    });
    return list;
  }

  /// Most recent result first.
  List<CricketMatch> get finishedMatches {
    final list = matches.where((m) => m.isFinished).toList();
    list.sort((a, b) {
      if (a.time == null) return 1;
      if (b.time == null) return -1;
      return b.time!.compareTo(a.time!);
    });
    return list;
  }

  factory TeamPageData.fromJson(
    Map<String, dynamic> json, {
    TeamInfo? fallback,
  }) {
    final teamJson = json['team'];
    final team = teamJson is Map
        ? TeamInfo.fromJson(Map<String, dynamic>.from(teamJson))
        : fallback ?? const TeamInfo(name: 'Team');
    final rawMatches = json['matches'];
    final rawSquad = json['squad'];
    return TeamPageData(
      // Keep the slug/logo we navigated with if the response
      // left them out.
      team: TeamInfo(
        name: team.name,
        slug: team.slug ?? fallback?.slug,
        logo: team.logo ?? fallback?.logo,
        country: team.country.isNotEmpty
            ? team.country
            : fallback?.country ?? '',
      ),
      matches: rawMatches is List
          ? rawMatches
                .whereType<Map>()
                .map((e) => CricketMatch.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      squad: rawSquad is List
          ? rawSquad
                .map((e) => e is Map ? _text(e['name']) ?? '' : _text(e) ?? '')
                .where((name) => name.isNotEmpty)
                .toList()
          : const [],
    );
  }
}

/// The team inside a standings / scorer row, whether the API sent
/// it as a nested object or as flat team_* fields.
TeamInfo _teamFrom(Map<String, dynamic> json) {
  final team = json['team'];
  if (team is Map) {
    final info = TeamInfo.fromJson(Map<String, dynamic>.from(team));
    return TeamInfo(
      name: info.name,
      slug: info.slug ?? _text(json['team_slug']),
      logo: info.logo ?? _text(json['team_logo'] ?? json['logo']),
      country: info.country,
    );
  }
  return TeamInfo(
    name: _text(json['team_name'] ?? team ?? json['name']) ?? 'Team',
    slug: _text(json['team_slug'] ?? json['slug']),
    logo: _text(json['team_logo'] ?? json['logo']),
  );
}

String? _text(Object? value) {
  if (value == null) return null;
  if (value is double && value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
