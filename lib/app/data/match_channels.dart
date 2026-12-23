import 'channel.dart';
import 'cricket_match.dart';
import 'playlist_service.dart';

/// Which playlist channels plausibly carry a match, plus the
/// friendly start-time labels shown next to upcoming matches.
///
/// Honest limit: the public playlists carry no programme guide
/// (EPG), so these are *suggested channels to try*, matched from
/// the competition / teams / country — never a guarantee that a
/// channel is showing this exact match.

/// Known cricket broadcasters per region, in the order they should
/// be suggested. A rule fires when any of its keywords appears in
/// the match's competition, teams or country.
const _rules = <({List<String> match, List<String> channels})>[
  (
    match: ['pakistan', 'psl', 'pakistan super league', 'asia cup'],
    channels: ['ptv sports', 'ten sports', 'a sports', 'geo super'],
  ),
  (
    match: ['india', 'ipl', 'indian premier league', 'ranji'],
    channels: ['star sports', 'willow', 'sony sports', 'dd sports'],
  ),
  (
    match: ['england', 'ashes', 'county', 'vitality blast', 'the hundred'],
    channels: ['sky sports', 'willow'],
  ),
  (
    match: ['australia', 'big bash', 'bbl', 'sheffield shield'],
    channels: ['fox cricket', 'fox sports', 'kayo', 'willow'],
  ),
  (
    match: ['south africa', 'sa20', 'proteas'],
    channels: ['supersport', 'willow'],
  ),
  (
    match: ['new zealand', 'black caps', 'super smash'],
    channels: ['sky sport', 'sky sports', 'willow'],
  ),
  (
    match: ['bangladesh', 'bpl', 'bangladesh premier league'],
    channels: ['t sports', 'gazi', 'gtv', 'willow'],
  ),
  (
    match: ['sri lanka', 'lpl', 'lanka premier league'],
    channels: ['sirasa', 'channel eye', 'willow'],
  ),
  (
    match: ['west indies', 'cpl', 'caribbean'],
    channels: ['flow sports', 'espn caribbean', 'willow'],
  ),
  (
    match: ['icc', 'world cup', 't20i', 'odi', 'test championship'],
    channels: ['willow', 'sky sports', 'star sports', 'ptv sports'],
  ),
];

/// Fallback order when no rule fires: the best-known cricket
/// channels in the playlist.
const _fallback = [
  'ptv sports',
  'willow',
  'ten sports',
  'geo super',
  'a sports',
  'sky sports',
  'star sports',
  'cricket',
];

/// Up to [limit] suggested channels for [match] from the loaded
/// playlist. Only cricket channels are suggested; duplicate names
/// (the playlist often carries several links for one channel)
/// collapse to the first link.
List<Channel> suggestedChannels(
  CricketMatch match,
  List<Channel> channels, {
  int limit = 4,
}) {
  final cricket = channels
      .where((c) => PlaylistService.isCricketChannel(c.name))
      .toList();
  if (cricket.isEmpty) return const [];

  final haystack =
      '${match.competition} ${match.home} ${match.away} ${match.country}'
          .toLowerCase();
  final wanted = <String>[];
  for (final rule in _rules) {
    if (rule.match.any(haystack.contains)) wanted.addAll(rule.channels);
  }
  wanted.addAll(_fallback);

  int score(Channel channel) {
    final name = channel.name.toLowerCase();
    for (var i = 0; i < wanted.length; i++) {
      if (name.contains(wanted[i])) return 1000 - i;
    }
    return 0;
  }

  final sorted = [...cricket]..sort((a, b) => score(b).compareTo(score(a)));
  final seen = <String>{};
  final result = <Channel>[];
  for (final channel in sorted) {
    if (!seen.add(channel.name.trim().toLowerCase())) continue;
    result.add(channel);
    if (result.length >= limit) break;
  }
  return result;
}

/// Stable identity for a match, used by reminders.
String matchKey(CricketMatch match) {
  final slug = match.slug?.trim() ?? '';
  if (slug.isNotEmpty) return slug;
  return '${match.home}|${match.away}|${match.time?.toIso8601String() ?? ''}';
}

/// "Pakistan vs India · Asia Cup" — shown in the player so it is
/// clear which match the suggested channel was opened for.
String matchTitle(CricketMatch match) {
  final teams = '${match.home} vs ${match.away}';
  return match.competition.isEmpty ? teams : '$teams · ${match.competition}';
}

/// "2:30 PM" in device-local time.
String formatClock12h(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final suffix = time.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $suffix';
}

/// Friendly Roman-Urdu start label: "2 ghante 15 minute mein",
/// "Kal 2:30 PM", "25 Dec, 2:30 PM". Times are device-local.
String formatStartCountdown(DateTime? time, {DateTime? now}) {
  if (time == null) return 'Waqt abhi confirm nahi';
  final current = now ?? DateTime.now();
  final diff = time.difference(current);
  if (diff.inMinutes <= 0) return 'Abhi start hone wala hai';

  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(time.year, time.month, time.day);
  final dayDiff = day.difference(today).inDays;
  if (dayDiff == 1) return 'Kal ${formatClock12h(time)}';
  if (dayDiff > 1) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${time.day} ${months[time.month - 1]}, ${formatClock12h(time)}';
  }

  final hours = diff.inHours;
  final minutes = diff.inMinutes % 60;
  if (hours == 0) {
    return minutes == 1
        ? '1 minute mein start hoga'
        : '$minutes minute mein start hoga';
  }
  final hourLabel = hours == 1 ? '1 ghanta' : '$hours ghante';
  if (minutes == 0) return '$hourLabel mein start hoga';
  return '$hourLabel $minutes minute mein start hoga';
}

/// 'WON' / 'LOST' / 'DRAW' for [teamName] in a finished match,
/// from the two innings totals, or null when the scores are
/// missing. The side with more runs won (a chasing side passes
/// the target, so its total is higher too).
String? teamResultLabel(CricketMatch match, String teamName) {
  if (!match.isFinished) return null;
  final homeRuns = _runs(match.homeScore);
  final awayRuns = _runs(match.awayScore);
  if (homeRuns == null || awayRuns == null) return null;
  if (homeRuns == awayRuns) return 'DRAW';
  final homeWon = homeRuns > awayRuns;
  final isHome = match.home.toLowerCase() == teamName.toLowerCase();
  final isAway = match.away.toLowerCase() == teamName.toLowerCase();
  if (!isHome && !isAway) return null;
  return (isHome == homeWon) ? 'WON' : 'LOST';
}

int? _runs(String? score) {
  if (score == null) return null;
  return int.tryParse(score.split('/').first.trim());
}
