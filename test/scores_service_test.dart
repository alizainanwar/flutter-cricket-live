import 'dart:convert';

import 'package:cricket_live/app/data/cricket_match.dart';
import 'package:cricket_live/app/data/scores_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Shape mirrors the live SportScore response checked on
/// 21 Dec 2026: no slug field (it hides in `url`), scores as
/// strings or null, generic status lines.
const _matchesJson = {
  'sport': 'cricket',
  'count': 3,
  'matches': [
    {
      'home': 'Pakistan',
      'away': 'India',
      'home_logo': 'https://example.com/pak.png',
      'away_logo': '',
      'home_score': '186/5',
      'away_score': null,
      'status': 'live',
      'status_text': 'Pakistan need 42 off 30 balls',
      'time': '2026-12-21T14:00:00+00:00',
      'competition': 'Asia Cup',
      'competition_logo': '',
      'url': '/cricket/match/pakistan-vs-india/',
      'home_slug': 'pakistan',
      'away_slug': 'india',
      'competition_slug': 'asia-cup',
      'country': '',
      'country_logo': '',
    },
    {
      'home': 'Uzbekistan',
      'away': 'Singapore',
      'home_score': null,
      'away_score': null,
      'status': 'upcoming',
      'status_text': 'Abnormal',
      'time': '2026-12-22T02:30:00+00:00',
      'competition': 'T20i Thailand Invitational',
      'url': '/cricket/match/uzbekistan-vs-singapore/',
    },
    {
      'home': 'Namibia',
      'away': 'United Arab Emirates',
      'home_score': '207/8',
      'away_score': '228/8',
      'status': 'finished',
      'status_text': 'Finished',
      'time': '2026-12-20T09:00:00+00:00',
      'competition': 'ICC Cricket World Cup League 2',
      'url': '/cricket/match/namibia-vs-united-arab-emirates/',
    },
  ],
};

const _detailJson = {
  'sport': 'cricket',
  'match': {
    'home': 'Namibia',
    'away': 'United Arab Emirates',
    'home_score': '207/8',
    'away_score': '228/8',
    'status': 'finished',
    'status_text': 'Finished',
    'time': '2026-12-20T09:00:00+00:00',
    'competition': 'ICC Cricket World Cup League 2',
    'url': '/cricket/match/namibia-vs-united-arab-emirates/',
    'cricket': {
      'home': {'runs': 207, 'wickets': 8, 'overs': '50'},
      'away': {'runs': 228, 'wickets': 8, 'overs': '50'},
    },
    'cricket_commentary': {
      'innings': [
        {
          'inning': 1,
          'team': 'away',
          'overs': [
            {
              'over': 1,
              'runs': 7,
              'balls': [
                {'ball': 1, 'runs': 1, 'extra': ''},
                {'ball': 2, 'runs': 4, 'extra': ''},
                {'ball': 3, 'runs': 0, 'extra': 'WD'},
                {'ball': 4, 'runs': 1, 'extra': ''},
              ],
            },
            {'over': 2, 'runs': 3, 'balls': []},
          ],
        },
        {
          'inning': 2,
          'team': 'home',
          'overs': [
            {'over': 1, 'runs': 2, 'balls': []},
          ],
        },
      ],
    },
  },
};

ScoresService serviceReturning(Map<String, Object?> json) {
  return ScoresService(
    client: MockClient((request) async {
      expect(request.headers['User-Agent'], contains('Mozilla'));
      return http.Response(jsonEncode(json), 200);
    }),
  );
}

void main() {
  test('matches parse with slug taken from the url', () async {
    final matches = await serviceReturning(_matchesJson).fetchMatches();
    expect(matches, hasLength(3));

    final live = matches.first;
    expect(live.isLive, isTrue);
    expect(live.slug, 'pakistan-vs-india');
    expect(live.homeScore, '186/5');
    expect(live.awayScore, isNull);
    expect(live.displayStatusText, 'Pakistan need 42 off 30 balls');

    // Generic API status lines are hidden.
    expect(matches[1].isUpcoming, isTrue);
    expect(matches[1].displayStatusText, '');
    expect(matches[2].isFinished, isTrue);
    expect(matches[2].displayStatusText, '');
  });

  test('detail parses innings summary in batting order + overs', () async {
    final detail = await serviceReturning(
      _detailJson,
    ).fetchMatchDetail('namibia-vs-united-arab-emirates');

    expect(detail.match.home, 'Namibia');
    expect(detail.summary.map((s) => s.team), [
      'United Arab Emirates',
      'Namibia',
    ]);
    expect(detail.summary.first.scoreText, '228/8');
    expect(detail.summary.first.overs, '50');

    expect(detail.overs, hasLength(2));
    expect(detail.overs.first.team, 'United Arab Emirates');
    expect(detail.overs.first.overs.first.runs, 7);
    expect(detail.overs.first.overs.first.balls, ['1', '4', 'WD', '1']);
    expect(detail.overs.first.bestOverRuns, 7);
  });

  test('full batting/bowling scorecard parses when present', () {
    final detail = MatchDetail.fromJson({
      'match': {
        'home': 'Pakistan',
        'away': 'India',
        'status': 'live',
        'url': '/cricket/match/pakistan-vs-india/',
        'scorecard': {
          'innings': [
            {
              'inning': 'Pakistan innings',
              'batting_runs': 186,
              'batting_balls': 120,
              'extras': {'total': 12, 'wides': 7, 'leg_byes': 4, 'byes': 1},
              'batting': [
                {
                  'name': 'Babar Azam',
                  'runs': 74,
                  'balls': 52,
                  'fours': 8,
                  'sixes': 1,
                  'sr': 142.3,
                  'out': false,
                  'dismissal': 'not out',
                },
                {
                  'name': 'Fakhar Zaman',
                  'runs': '31',
                  'balls': '20',
                  'fours': 4,
                  'sixes': 1,
                  'sr': '155.0',
                  'out': true,
                  'dismissal': 'c Rahul b Bumrah',
                },
              ],
              'bowling': [
                {
                  'name': 'Jasprit Bumrah',
                  'overs': '4',
                  'maidens': 0,
                  'runs': 28,
                  'wickets': 2,
                  'economy': 7.0,
                },
              ],
            },
          ],
        },
      },
    });

    final innings = detail.innings.single;
    expect(innings.title, 'Pakistan innings');
    expect(innings.totalText, '186 (120 balls)');
    expect(innings.extras, '12 (b 1, lb 4, w 7)');
    expect(innings.batting.first.isOut, isFalse);
    expect(innings.batting.first.strikeRate, '142.3');
    expect(innings.batting.last.isOut, isTrue);
    expect(innings.bowling.single.wickets, '2');
    expect(innings.bowling.single.economy, '7');
  });

  test('non-200 response throws', () async {
    final service = ScoresService(
      client: MockClient((_) async => http.Response('nope', 403)),
    );
    expect(service.fetchMatches(), throwsException);
  });
}
