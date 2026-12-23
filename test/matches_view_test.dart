import 'package:cricket_live/app/data/cricket_match.dart';
import 'package:cricket_live/app/data/reminder_library.dart';
import 'package:cricket_live/app/modules/match_detail/match_detail_controller.dart';
import 'package:cricket_live/app/modules/match_detail/match_detail_view.dart';
import 'package:cricket_live/app/modules/matches/matches_controller.dart';
import 'package:cricket_live/app/modules/matches/matches_view.dart';
import 'package:cricket_live/app/theme/app_theme.dart';
import 'package:cricket_live/app/widgets/match_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

List<CricketMatch> sampleMatches() {
  final now = DateTime.now();
  return [
    CricketMatch(
      slug: 'pakistan-vs-india',
      home: 'Pakistan',
      away: 'India',
      homeScore: '186/5',
      status: 'live',
      statusText: 'Pakistan need 42 off 30 balls',
      time: now.subtract(const Duration(hours: 2)),
      competition: 'Asia Cup',
    ),
    CricketMatch(
      slug: 'australia-vs-england',
      home: 'Australia',
      away: 'England',
      status: 'upcoming',
      time: now.add(const Duration(hours: 5)),
      competition: 'The Ashes',
    ),
    CricketMatch(
      slug: 'namibia-vs-uae',
      home: 'Namibia',
      away: 'United Arab Emirates',
      homeScore: '207/8',
      awayScore: '228/8',
      status: 'finished',
      time: now.subtract(const Duration(days: 1)),
      competition: 'ICC Cricket World Cup League 2',
    ),
  ];
}

Future<MatchesController> pumpMatches(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final controller = MatchesController(autoLoad: false)
    ..matches.value = sampleMatches()
    ..isLoading.value = false;
  Get.put<MatchesController>(controller);
  Get.put<ReminderLibrary>(ReminderLibrary(memory: {}), permanent: true);
  addTearDown(Get.reset);

  await tester.pumpWidget(
    GetMaterialApp(theme: AppTheme.light, home: const MatchesView()),
  );
  await tester.pump();
  return controller;
}

/// Drags the page list down until [finder] is built.
Future<void> scrollDownTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 12 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).first, const Offset(0, -320));
    await tester.pump();
  }
  expect(finder, findsWidgets);
}

void main() {
  for (final size in const [
    Size(320, 568),
    Size(360, 640),
    Size(390, 844),
    Size(1280, 800),
  ]) {
    testWidgets('matches list renders at $size', (tester) async {
      await pumpMatches(tester, size);
      expect(find.text('Matches'), findsOneWidget);
      expect(find.text('Abhi live hai — kis channel par?'), findsOneWidget);
      expect(find.text('Pakistan'), findsOneWidget);
      expect(find.text('186/5'), findsOneWidget);
      expect(find.text('LIVE'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('filter chips narrow the list', (tester) async {
    final controller = await pumpMatches(tester, const Size(390, 844));

    await tester.tap(find.text('Upcoming').first);
    await tester.pump();
    expect(find.text('Australia'), findsOneWidget);
    expect(find.text('Pakistan'), findsNothing);

    controller.selectFilter('Results');
    await tester.pump();
    expect(find.text('Namibia'), findsOneWidget);
    expect(find.text('Australia'), findsNothing);
  });

  testWidgets('empty live filter explains itself', (tester) async {
    final controller = await pumpMatches(tester, const Size(390, 844));
    controller
      ..matches.value = sampleMatches().where((m) => !m.isLive).toList()
      ..selectFilter('Live');
    await tester.pump();
    expect(find.text('No match is live right now'), findsOneWidget);
  });

  testWidgets('error state offers a retry', (tester) async {
    final controller = await pumpMatches(tester, const Size(390, 844));
    controller
      ..matches.clear()
      ..hasError.value = true;
    await tester.pump();
    expect(find.text('Scores could not load'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  test('stale upcoming matches are dropped, results newest first', () {
    final now = DateTime.now();
    final controller = MatchesController(autoLoad: false)
      ..matches.value = [
        CricketMatch(
          home: 'Old',
          away: 'Stale',
          status: 'upcoming',
          time: now.subtract(const Duration(days: 3)),
        ),
        CricketMatch(
          home: 'Soon',
          away: 'Later',
          status: 'upcoming',
          time: now.add(const Duration(hours: 3)),
        ),
        CricketMatch(
          home: 'Older',
          away: 'Result',
          status: 'finished',
          time: now.subtract(const Duration(days: 2)),
        ),
        CricketMatch(
          home: 'Newer',
          away: 'Result',
          status: 'finished',
          time: now.subtract(const Duration(hours: 4)),
        ),
      ];
    expect(controller.upcomingMatches.map((m) => m.home), ['Soon']);
    expect(controller.finishedMatches.map((m) => m.home), ['Newer', 'Older']);
  });

  test('match time formatting', () {
    final now = DateTime(2026, 12, 21, 10);
    expect(
      formatMatchTime(DateTime(2026, 12, 21, 19, 30), now: now),
      'Today 19:30',
    );
    expect(
      formatMatchTime(DateTime(2026, 12, 22, 14), now: now),
      'Tomorrow 14:00',
    );
    expect(
      formatMatchTime(DateTime(2026, 12, 25, 9, 5), now: now),
      '25 Dec, 09:05',
    );
    expect(formatMatchTime(null, now: now), 'UPCOMING');
  });

  for (final size in const [Size(320, 568), Size(390, 844), Size(1280, 800)]) {
    testWidgets('match detail renders summary + overs at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final match = sampleMatches().last;
      final controller = MatchDetailController(match, autoLoad: false)
        ..isLoading.value = false
        ..detail.value = MatchDetail(
          match: match,
          summary: const [
            InningsSummary(
              team: 'United Arab Emirates',
              runs: '228',
              wickets: '8',
              overs: '50',
            ),
            InningsSummary(
              team: 'Namibia',
              runs: '207',
              wickets: '8',
              overs: '50',
            ),
          ],
          overs: const [
            InningsOvers(
              team: 'United Arab Emirates',
              overs: [
                OverDetail(over: 1, runs: 7, balls: ['1', '4', 'WD', '1']),
                OverDetail(over: 2, runs: 12, balls: ['6', '4', '1', '1']),
              ],
            ),
            InningsOvers(
              team: 'Namibia',
              overs: [
                OverDetail(over: 1, runs: 2, balls: ['0', '1', '1']),
              ],
            ),
          ],
        );
      Get.put<MatchDetailController>(controller);
      addTearDown(Get.reset);

      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.light, home: const MatchDetailView()),
      );
      await tester.pump();

      expect(find.text('Innings summary'), findsOneWidget);
      expect(find.text('228/8'), findsWidgets);

      // Switch to the second innings tab.
      await scrollDownTo(tester, find.byKey(const ValueKey('innings-tab-1')));
      await tester.ensureVisible(find.byKey(const ValueKey('innings-tab-1')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('innings-tab-1')));
      await tester.pump();
      await scrollDownTo(tester, find.text('2 runs'));
      expect(find.text('Over by over'), findsOneWidget);
      expect(find.text('2 runs'), findsOneWidget);

      await scrollDownTo(tester, find.text('Powered by SportScore'));
      expect(find.text('Powered by SportScore'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
