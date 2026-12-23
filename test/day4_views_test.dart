import 'package:cricket_live/app/data/channel.dart';
import 'package:cricket_live/app/data/channel_library.dart';
import 'package:cricket_live/app/data/competition.dart';
import 'package:cricket_live/app/data/cricket_match.dart';
import 'package:cricket_live/app/data/reminder_library.dart';
import 'package:cricket_live/app/data/team_library.dart';
import 'package:cricket_live/app/modules/competition/competition_controller.dart';
import 'package:cricket_live/app/modules/competition/competition_view.dart';
import 'package:cricket_live/app/modules/favourites/favourites_view.dart';
import 'package:cricket_live/app/modules/team/team_controller.dart';
import 'package:cricket_live/app/modules/team/team_view.dart';
import 'package:cricket_live/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _sizes = [
  Size(320, 568),
  Size(360, 640),
  Size(390, 844),
  Size(1280, 800),
];

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

TeamPageData _teamData() {
  final now = DateTime.now();
  return TeamPageData(
    team: const TeamInfo(name: 'Pakistan', slug: 'pakistan'),
    squad: const ['Babar Azam', 'Shaheen Afridi'],
    matches: [
      CricketMatch(
        home: 'Pakistan',
        away: 'India',
        homeSlug: 'pakistan',
        awaySlug: 'india',
        status: 'upcoming',
        time: now.add(const Duration(days: 2)),
        competition: 'Asia Cup',
        competitionSlug: 'asia-cup',
      ),
      CricketMatch(
        home: 'Australia',
        away: 'Pakistan',
        homeSlug: 'australia',
        awaySlug: 'pakistan',
        homeScore: '200/8',
        awayScore: '201/5',
        status: 'finished',
        time: now.subtract(const Duration(days: 1)),
        competition: 'ODI Series',
        competitionSlug: 'odi-series',
      ),
    ],
  );
}

void main() {
  for (final size in _sizes) {
    testWidgets('team page renders fixtures and results at $size', (
      tester,
    ) async {
      _setSize(tester, size);
      Get.put<TeamLibrary>(TeamLibrary(memory: {})..onInit(), permanent: true);
      Get.put<ReminderLibrary>(ReminderLibrary(memory: {}), permanent: true);
      final controller =
          TeamController(
              const TeamArgs(TeamInfo(name: 'Pakistan', slug: 'pakistan')),
              autoLoad: false,
            )
            ..data.value = _teamData()
            ..isLoading.value = false;
      Get.put<TeamController>(controller);
      addTearDown(Get.reset);

      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.light, home: const TeamView()),
      );
      await tester.pump();

      expect(find.text('Pakistan'), findsWidgets);
      expect(find.text('Upcoming fixtures'), findsOneWidget);
      // Stat strip from the one finished result (Pakistan won).
      expect(find.text('WIN RATE'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('India'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('competition table and scorers render at $size', (
      tester,
    ) async {
      _setSize(tester, size);
      final controller =
          CompetitionController(
              const CompetitionArgs(name: 'Asia Cup', slug: 'asia-cup'),
              autoLoad: false,
            )
            ..standings.value = const [
              StandingRow(
                position: 1,
                team: TeamInfo(name: 'Pakistan', slug: 'pakistan'),
                played: '5',
                won: '4',
                lost: '1',
                points: '8',
                netRunRate: '+0.815',
              ),
              StandingRow(
                position: 2,
                team: TeamInfo(name: 'India', slug: 'india'),
                played: '5',
                won: '3',
                lost: '2',
                points: '6',
                netRunRate: '+0.420',
              ),
            ]
            ..topScorers.value = const [
              TopScorer(
                rank: 1,
                name: 'Babar Azam',
                team: TeamInfo(name: 'Pakistan', slug: 'pakistan'),
                runs: '412',
                matches: '8',
                average: '58.85',
              ),
            ]
            ..isLoading.value = false;
      Get.put<CompetitionController>(controller);
      addTearDown(Get.reset);

      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.light, home: const CompetitionView()),
      );
      await tester.pump();

      expect(find.text('Points table'), findsWidgets);
      expect(find.text('Pakistan'), findsWidgets);
      expect(find.text('8'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Top scorers').last);
      await tester.pump();
      expect(find.text('Babar Azam'), findsOneWidget);
      expect(find.text('412'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('favourites combines teams and channels at $size', (
      tester,
    ) async {
      _setSize(tester, size);
      final teams = TeamLibrary(memory: {})..onInit();
      teams.toggleFavourite(const TeamInfo(name: 'Pakistan', slug: 'pakistan'));
      final channels = ChannelLibrary(memory: {})..onInit();
      channels.toggleFavourite(
        const Channel(name: 'PTV Sports', url: 'https://example.com/ptv.m3u8'),
      );
      Get.put<TeamLibrary>(teams, permanent: true);
      Get.put<ChannelLibrary>(channels, permanent: true);
      Get.put<ReminderLibrary>(ReminderLibrary(memory: {}), permanent: true);
      addTearDown(Get.reset);

      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.light, home: const FavouritesView()),
      );
      await tester.pump();

      expect(find.text('Favourites'), findsOneWidget);
      expect(find.text('Your teams'), findsOneWidget);
      expect(find.text('Pakistan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('competition empty states explain themselves', (tester) async {
    _setSize(tester, const Size(390, 844));
    final controller = CompetitionController(
      const CompetitionArgs(name: 'Big Bash League', slug: 'big-bash-league'),
      autoLoad: false,
    )..isLoading.value = false;
    Get.put<CompetitionController>(controller);
    addTearDown(Get.reset);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const CompetitionView()),
    );
    await tester.pump();
    expect(find.text('No points table yet'), findsOneWidget);

    controller.selectTab(1);
    await tester.pump();
    expect(find.text('No top scorers yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('team page star toggles the favourite', (tester) async {
    _setSize(tester, const Size(390, 844));
    final library = TeamLibrary(memory: {})..onInit();
    Get.put<TeamLibrary>(library, permanent: true);
    Get.put<ReminderLibrary>(ReminderLibrary(memory: {}), permanent: true);
    final controller =
        TeamController(
            const TeamArgs(TeamInfo(name: 'Pakistan', slug: 'pakistan')),
            autoLoad: false,
          )
          ..data.value = _teamData()
          ..isLoading.value = false;
    Get.put<TeamController>(controller);
    addTearDown(Get.reset);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const TeamView()),
    );
    await tester.pump();

    expect(library.favourites, isEmpty);
    await tester.tap(find.byIcon(Icons.star_border_rounded).first);
    await tester.pump();
    expect(library.favourites.single.slug, 'pakistan');
  });
}
