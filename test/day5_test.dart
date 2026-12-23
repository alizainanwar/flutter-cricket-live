import 'package:cricket_live/app/data/channel.dart';
import 'package:cricket_live/app/data/channel_library.dart';
import 'package:cricket_live/app/data/competition.dart';
import 'package:cricket_live/app/data/cricket_match.dart';
import 'package:cricket_live/app/data/match_channels.dart';
import 'package:cricket_live/app/data/reminder_library.dart';
import 'package:cricket_live/app/data/team_library.dart';
import 'package:cricket_live/app/modules/competition/competition_controller.dart';
import 'package:cricket_live/app/modules/competition/competition_view.dart';
import 'package:cricket_live/app/modules/favourites/favourites_view.dart';
import 'package:cricket_live/app/modules/home/home_controller.dart';
import 'package:cricket_live/app/modules/home/home_view.dart';
import 'package:cricket_live/app/modules/match_detail/match_detail_controller.dart';
import 'package:cricket_live/app/modules/match_detail/match_detail_view.dart';
import 'package:cricket_live/app/modules/matches/matches_controller.dart';
import 'package:cricket_live/app/modules/player/player_controller.dart';
import 'package:cricket_live/app/modules/player/player_view.dart';
import 'package:cricket_live/app/modules/watch/watch_controller.dart';
import 'package:cricket_live/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _channels = [
  Channel(name: 'Willow Cricket', url: 'https://example.com/willow.m3u8'),
  Channel(name: 'Geo Super', url: 'https://example.com/geo.m3u8'),
  Channel(name: 'City News', url: 'https://example.com/news.m3u8'),
  Channel(name: 'PTV Sports', url: 'https://example.com/ptv.m3u8'),
  Channel(name: 'PTV Sports', url: 'https://example.com/ptv2.m3u8'),
  Channel(name: 'Ten Sports', url: 'https://example.com/ten.m3u8'),
  Channel(name: 'A Sports', url: 'https://example.com/asports.m3u8'),
  Channel(name: 'Sky Sports Cricket', url: 'https://example.com/sky.m3u8'),
  Channel(name: 'Star Sports 1', url: 'https://example.com/star.m3u8'),
];

CricketMatch _match({
  String home = 'Pakistan',
  String away = 'India',
  String competition = 'Asia Cup',
  String status = 'live',
  DateTime? time,
}) => CricketMatch(
  slug: 'pakistan-vs-india',
  home: home,
  away: away,
  homeScore: status == 'live' ? '186/5' : null,
  status: status,
  time: time,
  competition: competition,
);

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('suggestedChannels', () {
    test('Pakistan / Asia Cup suggests Pakistani channels first', () {
      final names = suggestedChannels(
        _match(),
        _channels,
      ).map((c) => c.name).toList();
      expect(names, ['PTV Sports', 'Ten Sports', 'A Sports', 'Geo Super']);
    });

    test('IPL suggests Star Sports, Ashes suggests Sky Sports', () {
      expect(
        suggestedChannels(
          _match(home: 'Mumbai Indians', away: 'CSK', competition: 'IPL'),
          _channels,
        ).first.name,
        'Star Sports 1',
      );
      expect(
        suggestedChannels(
          _match(home: 'England', away: 'Australia', competition: 'The Ashes'),
          _channels,
        ).first.name,
        'Sky Sports Cricket',
      );
    });

    test('unknown match falls back to top cricket channels, deduped', () {
      final names = suggestedChannels(
        _match(home: 'Namibia', away: 'Nepal', competition: 'League 2'),
        _channels,
      ).map((c) => c.name).toList();
      expect(names.first, 'PTV Sports');
      expect(names.toSet(), hasLength(names.length));
      expect(names, isNot(contains('City News')));
    });

    test('no cricket channels in playlist gives an empty list', () {
      expect(
        suggestedChannels(_match(), const [
          Channel(name: 'City News', url: 'https://example.com/news.m3u8'),
        ]),
        isEmpty,
      );
    });
  });

  group('formatStartCountdown', () {
    final now = DateTime(2026, 12, 23, 10);

    test('same-day countdowns in Roman Urdu', () {
      expect(
        formatStartCountdown(now.add(const Duration(minutes: 45)), now: now),
        '45 minute mein start hoga',
      );
      expect(
        formatStartCountdown(
          now.add(const Duration(hours: 2, minutes: 15)),
          now: now,
        ),
        '2 ghante 15 minute mein start hoga',
      );
      expect(
        formatStartCountdown(now.add(const Duration(hours: 1)), now: now),
        '1 ghanta mein start hoga',
      );
      expect(
        formatStartCountdown(now.add(const Duration(minutes: 1)), now: now),
        '1 minute mein start hoga',
      );
    });

    test('tomorrow and later use Kal / date with 12h clock', () {
      expect(
        formatStartCountdown(DateTime(2026, 12, 24, 14, 30), now: now),
        'Kal 2:30 PM',
      );
      expect(
        formatStartCountdown(DateTime(2026, 12, 27, 19), now: now),
        '27 Dec, 7:00 PM',
      );
    });

    test('past and missing times', () {
      expect(
        formatStartCountdown(
          now.subtract(const Duration(minutes: 5)),
          now: now,
        ),
        'Abhi start hone wala hai',
      );
      expect(formatStartCountdown(null, now: now), 'Waqt abhi confirm nahi');
    });
  });

  test('teamResultLabel reads WON / LOST / DRAW from totals', () {
    final match = CricketMatch(
      home: 'Australia',
      away: 'Pakistan',
      homeScore: '200/8',
      awayScore: '201/5',
      status: 'finished',
    );
    expect(teamResultLabel(match, 'Pakistan'), 'WON');
    expect(teamResultLabel(match, 'Australia'), 'LOST');
    expect(teamResultLabel(match, 'India'), isNull);
    expect(teamResultLabel(_match(), 'Pakistan'), isNull);
  });

  test('reminders toggle, persist and sort soonest first', () {
    final memory = <String, dynamic>{};
    final library = ReminderLibrary(memory: memory)..onInit();
    final later = _match(
      status: 'upcoming',
      time: DateTime.now().add(const Duration(days: 2)),
    );
    final sooner = CricketMatch(
      slug: 'australia-vs-england',
      home: 'Australia',
      away: 'England',
      status: 'upcoming',
      time: DateTime.now().add(const Duration(hours: 3)),
      competition: 'The Ashes',
    );
    library.toggle(later);
    library.toggle(sooner);
    expect(library.isSet(later), isTrue);
    expect(library.reminders.map((r) => r.home), ['Australia', 'Pakistan']);

    final reloaded = ReminderLibrary(memory: memory)..onInit();
    expect(reloaded.reminders, hasLength(2));
    expect(reloaded.reminders.first.title, 'Australia vs England');

    library.toggle(later);
    expect(library.isSet(later), isFalse);
    expect(library.reminders, hasLength(1));
  });

  test('white theme tokens', () {
    expect(AppTheme.light.brightness, Brightness.light);
    expect(AppTheme.light.scaffoldBackgroundColor, AppColors.background);
    expect(cardDecoration().color, Colors.white);
  });

  for (final size in const [Size(320, 568), Size(360, 640), Size(390, 844)]) {
    testWidgets('watch tab shows live + upcoming sections at $size', (
      tester,
    ) async {
      _setSize(tester, size);
      final library = Get.put<ChannelLibrary>(ChannelLibrary(memory: {}));
      Get.put<TeamLibrary>(TeamLibrary(memory: {}), permanent: true);
      final reminders = Get.put<ReminderLibrary>(
        ReminderLibrary(memory: {}),
        permanent: true,
      );
      final watch = WatchController(autoLoad: false, library: library)
        ..channels.value = [..._channels]
        ..isLoading.value = false;
      Get.put<WatchController>(watch);
      Get.put<HomeController>(HomeController());
      final upcoming = _match(
        home: 'Australia',
        away: 'England',
        competition: 'The Ashes',
        status: 'upcoming',
        time: DateTime.now().add(const Duration(hours: 2, minutes: 15)),
      );
      // Distinct slug so the reminder key differs from the live match.
      final upcomingMatch = CricketMatch(
        slug: 'australia-vs-england',
        home: upcoming.home,
        away: upcoming.away,
        status: 'upcoming',
        time: upcoming.time,
        competition: upcoming.competition,
      );
      Get.put<MatchesController>(
        MatchesController(autoLoad: false)
          ..matches.value = [_match(), upcomingMatch]
          ..isLoading.value = false,
      );
      addTearDown(Get.reset);

      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.light, home: const HomeView()),
      );
      await tester.pump();

      expect(find.text('Abhi live hai — kis channel par?'), findsOneWidget);
      expect(find.text('PTV Sports'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Aaj ke matches — kab start honge?'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('Aaj ke matches — kab start honge?'), findsOneWidget);
      expect(find.textContaining('ghante'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('Remind me'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.text('Remind me'));
      await tester.pump();
      expect(reminders.isSet(upcomingMatch), isTrue);
      expect(find.text('Reminder set'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('favourites shows Mere reminders on its own', (tester) async {
    _setSize(tester, const Size(390, 844));
    Get.put<ChannelLibrary>(ChannelLibrary(memory: {}), permanent: true);
    Get.put<TeamLibrary>(TeamLibrary(memory: {}), permanent: true);
    final reminders = Get.put<ReminderLibrary>(
      ReminderLibrary(memory: {}),
      permanent: true,
    )..onInit();
    reminders.toggle(
      _match(
        status: 'upcoming',
        time: DateTime.now().add(const Duration(hours: 5)),
      ),
    );
    addTearDown(Get.reset);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const FavouritesView()),
    );
    await tester.pump();

    expect(find.text('Mere reminders'), findsOneWidget);
    expect(find.text('Pakistan vs India'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(find.text('No favourites yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('centre play falls back to the Watch tab', (tester) async {
    _setSize(tester, const Size(390, 844));
    final library = Get.put<ChannelLibrary>(ChannelLibrary(memory: {}));
    Get.put<TeamLibrary>(TeamLibrary(memory: {}), permanent: true);
    Get.put<ReminderLibrary>(ReminderLibrary(memory: {}), permanent: true);
    Get.put<WatchController>(
      WatchController(autoLoad: false, library: library)
        ..isLoading.value = false,
    );
    final home = Get.put<HomeController>(HomeController());
    Get.put<MatchesController>(
      MatchesController(autoLoad: false)..isLoading.value = false,
    );
    addTearDown(Get.reset);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const HomeView()),
    );
    await tester.pump();
    await tester.tap(find.text('Matches'));
    await tester.pump();
    expect(home.tabIndex.value, 1);

    await tester.tap(find.byKey(const ValueKey('centre-play-button')));
    await tester.pump();
    expect(home.tabIndex.value, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('match detail offers suggested channels', (tester) async {
    _setSize(tester, const Size(390, 844));
    final library = Get.put<ChannelLibrary>(ChannelLibrary(memory: {}));
    Get.put<WatchController>(
      WatchController(autoLoad: false, library: library)
        ..channels.value = [..._channels]
        ..isLoading.value = false,
    );
    Get.put<MatchDetailController>(
      MatchDetailController(_match(), autoLoad: false)
        ..isLoading.value = false
        ..detail.value = MatchDetail(match: _match()),
    );
    addTearDown(Get.reset);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const MatchDetailView()),
    );
    await tester.pump();

    expect(find.text('Kis channel par dekhen?'), findsOneWidget);
    expect(find.text('PTV Sports'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('player shows match info and switch cards', (tester) async {
    _setSize(tester, const Size(320, 568));
    final library = ChannelLibrary(memory: {})..onInit();
    Get.put<PlayerController>(
      PlayerController(
        PlayerArgs(
          channel: _channels[3],
          channels: _channels,
          matchTitle: 'Pakistan vs India · Asia Cup',
        ),
        library: library,
        autoStart: false,
      )..onInit(),
    );
    addTearDown(Get.reset);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const PlayerView()),
    );
    await tester.pump();

    expect(find.text('Pakistan vs India · Asia Cup'), findsWidgets);
    expect(find.text('Follow'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Switch channel'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Prev channel'), findsOneWidget);
    expect(find.text('Next channel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('competition hero pill and playoff line', (tester) async {
    _setSize(tester, const Size(390, 844));
    final controller =
        CompetitionController(
            const CompetitionArgs(name: 'Asia Cup', slug: 'asia-cup'),
            autoLoad: false,
          )
          ..standings.value = [
            for (var i = 1; i <= 6; i++)
              StandingRow(
                position: i,
                team: TeamInfo(name: 'Team $i', slug: 'team-$i'),
                played: '5',
                won: '3',
                lost: '2',
                points: '${12 - i}',
              ),
          ]
          ..isLoading.value = false;
    Get.put<CompetitionController>(controller);
    addTearDown(Get.reset);

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.light, home: const CompetitionView()),
    );
    await tester.pump();

    expect(find.text('6 TEAMS'), findsOneWidget);
    expect(find.text('Playoff line (top 4)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
