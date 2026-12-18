import 'package:cricket_live/app/data/channel.dart';
import 'package:cricket_live/app/modules/home/home_controller.dart';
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
];

Future<WatchController> pumpHome(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final watch = WatchController(autoLoad: false)
    ..channels.value = [..._channels]
    ..isLoading.value = false;
  Get.put<WatchController>(watch);
  Get.put<HomeController>(HomeController());
  addTearDown(Get.reset);

  await tester.pumpWidget(
    GetMaterialApp(theme: AppTheme.dark, home: const HomeView()),
  );
  await tester.pump();
  return watch;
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
    final watch = await pumpHome(tester, const Size(390, 844));
    watch.onSearchChanged('willow');
    await tester.pump();
    expect(find.text('Willow Cricket'), findsOneWidget);
    expect(find.text('PTV Sports'), findsNothing);
  });

  testWidgets('empty search shows a friendly state', (tester) async {
    final watch = await pumpHome(tester, const Size(390, 844));
    watch.onSearchChanged('zzzz');
    await tester.pump();
    expect(find.text('No channel found'), findsOneWidget);
  });

  testWidgets('error state offers a retry', (tester) async {
    final watch = await pumpHome(tester, const Size(390, 844));
    watch
      ..channels.clear()
      ..hasError.value = true;
    await tester.pump();
    expect(find.text('Channels could not load'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
