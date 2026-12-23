import 'package:cricket_live/app/data/channel.dart';
import 'package:cricket_live/app/data/channel_library.dart';
import 'package:cricket_live/app/data/reminder_library.dart';
import 'package:cricket_live/app/data/team_library.dart';
import 'package:cricket_live/app/modules/home/home_controller.dart';
import 'package:cricket_live/app/modules/matches/matches_controller.dart';
import 'package:cricket_live/app/modules/home/home_view.dart';
import 'package:cricket_live/app/modules/watch/watch_controller.dart';
import 'package:cricket_live/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _channels = [
  Channel(
    name: 'PTV Sports',
    url: 'https://example.com/ptv.m3u8',
    group: 'Sports',
  ),
  Channel(
    name: 'Willow Cricket',
    url: 'https://example.com/willow.m3u8',
    group: 'Sports',
  ),
  Channel(
    name: 'Geo Super',
    url: 'https://example.com/geo.m3u8',
    group: 'Sports',
  ),
  Channel(
    name: 'City News',
    url: 'https://example.com/news.m3u8',
    group: 'News',
  ),
];

Future<({WatchController watch, ChannelLibrary library})> pumpHome(
  WidgetTester tester,
  Size size,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final library = Get.put<ChannelLibrary>(ChannelLibrary(memory: {}));
  Get.put<TeamLibrary>(TeamLibrary(memory: {}), permanent: true);
  Get.put<ReminderLibrary>(ReminderLibrary(memory: {}), permanent: true);
  final watch = WatchController(autoLoad: false, library: library)
    ..channels.value = [..._channels]
    ..isLoading.value = false;
  Get.put<WatchController>(watch);
  Get.put<HomeController>(HomeController());
  Get.put<MatchesController>(
    MatchesController(autoLoad: false)..isLoading.value = false,
  );
  addTearDown(Get.reset);

  await tester.pumpWidget(
    GetMaterialApp(theme: AppTheme.light, home: const HomeView()),
  );
  await tester.pump();
  return (watch: watch, library: library);
}

void main() {
  for (final size in const [
    Size(320, 568),
    Size(360, 640),
    Size(390, 844),
    Size(1280, 800),
  ]) {
    testWidgets('watch grid renders at $size', (tester) async {
      await pumpHome(tester, size);
      expect(find.text('Cricket Live'), findsOneWidget);
      expect(find.text('PTV Sports'), findsOneWidget);
      expect(find.text('Watch Live'), findsOneWidget);
      expect(find.text('Matches'), findsOneWidget);
      expect(find.text('Favourites'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('search filters the channel grid', (tester) async {
    final (:watch, library: _) = await pumpHome(tester, const Size(390, 844));
    watch.onSearchChanged('willow');
    await tester.pump();
    expect(find.text('Willow Cricket'), findsOneWidget);
    expect(find.text('PTV Sports'), findsNothing);
  });

  testWidgets('empty search shows a friendly state', (tester) async {
    final (:watch, library: _) = await pumpHome(tester, const Size(390, 844));
    watch.onSearchChanged('zzzz');
    await tester.pump();
    expect(find.text('No channel found'), findsOneWidget);
  });

  testWidgets('error state offers a retry', (tester) async {
    final (:watch, library: _) = await pumpHome(tester, const Size(390, 844));
    watch
      ..channels.clear()
      ..hasError.value = true;
    await tester.pump();
    expect(find.text('Channels could not load'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('category chips filter by group and cricket', (tester) async {
    final (:watch, library: _) = await pumpHome(tester, const Size(390, 844));
    expect(watch.categories, ['All', 'Cricket', 'News', 'Sports']);

    await tester.tap(find.text('News').first);
    await tester.pump();
    expect(find.text('City News'), findsOneWidget);
    expect(find.text('PTV Sports'), findsNothing);

    watch.selectCategory('Cricket');
    await tester.pump();
    expect(find.text('PTV Sports'), findsOneWidget);
    expect(find.text('City News'), findsNothing);
  });

  testWidgets('recently watched row appears and clears', (tester) async {
    final (:watch, :library) = await pumpHome(tester, const Size(390, 844));
    expect(find.text('Recently watched'), findsNothing);

    library.recordWatched(_channels.first);
    await tester.pump();
    expect(find.text('Recently watched'), findsOneWidget);

    // The row hides while searching so results stay clean.
    watch.onSearchChanged('geo');
    await tester.pump();
    expect(find.text('Recently watched'), findsNothing);
    watch.onSearchChanged('');
    await tester.pump();

    await tester.tap(find.text('Clear'));
    await tester.pump();
    expect(find.text('Recently watched'), findsNothing);
  });

  testWidgets('starred channel shows on the Favourites tab', (tester) async {
    final (watch: _, :library) = await pumpHome(tester, const Size(390, 844));
    library.toggleFavourite(_channels[1]);
    await tester.pump();

    await tester.tap(find.text('Favourites'));
    await tester.pump();
    expect(find.text('1 channel saved'), findsOneWidget);
    expect(find.text('Willow Cricket'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty favourites tab explains the star', (tester) async {
    await pumpHome(tester, const Size(390, 844));
    await tester.tap(find.text('Favourites'));
    await tester.pump();
    expect(find.text('No favourites yet'), findsOneWidget);
  });
}
