import 'dart:convert';

import 'package:cricket_live/app/data/competition.dart';
import 'package:cricket_live/app/data/scores_service.dart';
import 'package:cricket_live/app/data/team_library.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('standings parse flat rows, sorted by position', () {
    final rows = StandingRow.listFromJson({
      'standings': [
        {
          'position': 2,
          'team': {'name': 'India', 'slug': 'india', 'logo': ''},
          'played': 5,
          'won': 3,
          'lost': 2,
          'points': 6,
          'net_run_rate': '+0.420',
        },
        {
          'rank': '1',
          'team_name': 'Pakistan',
          'team_slug': 'pakistan',
          'matches': '5',
          'wins': '4',
          'losses': '1',
          'pts': '8',
          'nrr': '+0.815',
        },
      ],
    });
    expect(rows.map((r) => r.team.name), ['Pakistan', 'India']);
    expect(rows.first.points, '8');
    expect(rows.first.netRunRate, '+0.815');
    expect(rows.last.team.slug, 'india');
  });

  test('standings parse grouped tables', () {
    final rows = StandingRow.listFromJson({
      'groups': [
        {
          'name': 'Group A',
          'standings': [
            {'team': 'Australia', 'played': 3, 'points': 6},
          ],
        },
        {
          'name': 'Group B',
          'standings': [
            {'team': 'England', 'played': 3, 'points': 4},
          ],
        },
      ],
    });
    expect(rows.map((r) => r.team.name), ['Australia', 'England']);
    expect(rows.last.position, 2);
  });

  test('top scorers parse with detail line', () {
    final scorers = TopScorer.listFromJson({
      'topscorers': [
        {
          'name': 'Babar Azam',
          'team': 'Pakistan',
          'team_slug': 'pakistan',
          'runs': 412,
          'matches': 8,
          'average': 58.85,
          'strike_rate': 131.4,
          'hundreds': 1,
          'fifties': 3,
        },
      ],
    });
    final scorer = scorers.single;
    expect(scorer.rank, 1);
    expect(scorer.runs, '412');
    expect(scorer.detailLine, contains('Pakistan'));
    expect(scorer.detailLine, contains('Avg 58.85'));
    expect(scorer.detailLine, contains('SR 131.4'));
  });

  test('team page parses fixtures, results and squad', () {
    final now = DateTime.now().toUtc();
    final data = TeamPageData.fromJson({
      'team': {
        'name': 'Pakistan',
        'slug': 'pakistan',
        'logo': '',
        'country': '',
      },
      'squad': [
        {'name': 'Babar Azam'},
        'Shaheen Afridi',
        {'name': ''},
      ],
      'matches': [
        {
          'home': 'Pakistan',
          'away': 'India',
          'status': 'upcoming',
          'time': now.add(const Duration(days: 2)).toIso8601String(),
          'competition': 'Asia Cup',
          'url': '/cricket/match/pakistan-vs-india/',
        },
        {
          'home': 'Australia',
          'away': 'Pakistan',
          'home_score': '200/8',
          'away_score': '201/5',
          'status': 'finished',
          'time': now.subtract(const Duration(days: 1)).toIso8601String(),
          'competition': 'ODI Series',
          'url': '/cricket/match/australia-vs-pakistan/',
        },
      ],
    });
    expect(data.team.name, 'Pakistan');
    expect(data.upcomingMatches.single.away, 'India');
    expect(data.finishedMatches.single.awayScore, '201/5');
    expect(data.squad, ['Babar Azam', 'Shaheen Afridi']);
  });

  test('standings and top scorers 404 becomes empty, not an error', () async {
    final service = ScoresService(
      client: MockClient((_) async => http.Response('not found', 404)),
    );
    expect(await service.fetchStandings('big-bash-league'), isEmpty);
    expect(await service.fetchTopScorers('big-bash-league'), isEmpty);
  });

  test('standings service parses a 200 response', () async {
    final service = ScoresService(
      client: MockClient((request) async {
        expect(request.url.path, contains('standings'));
        return http.Response(
          jsonEncode({
            'standings': [
              {'team': 'Pakistan', 'team_slug': 'pakistan', 'points': 8},
            ],
          }),
          200,
        );
      }),
    );
    final rows = await service.fetchStandings('asia-cup');
    expect(rows.single.team.name, 'Pakistan');
  });

  test('favourite teams persist through the library', () {
    final memory = <String, dynamic>{};
    final library = TeamLibrary(memory: memory)..onInit();
    const pakistan = TeamInfo(name: 'Pakistan', slug: 'pakistan');

    expect(library.isFavourite(pakistan), isFalse);
    library.toggleFavourite(pakistan);
    expect(library.isFavourite(pakistan), isTrue);

    // A fresh library over the same storage sees the favourite.
    final reloaded = TeamLibrary(memory: memory)..onInit();
    expect(reloaded.favourites.single.name, 'Pakistan');

    reloaded.toggleFavourite(pakistan);
    expect(reloaded.favourites, isEmpty);

    // Teams without a slug cannot be favourited.
    reloaded.toggleFavourite(const TeamInfo(name: 'No Slug'));
    expect(reloaded.favourites, isEmpty);
  });
}
