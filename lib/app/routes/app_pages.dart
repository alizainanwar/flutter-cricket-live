import 'package:get/get.dart';

import '../data/channel.dart';
import '../data/cricket_match.dart';
import '../modules/home/home_controller.dart';
import '../modules/match_detail/match_detail_controller.dart';
import '../modules/match_detail/match_detail_view.dart';
import '../modules/matches/matches_controller.dart';
import '../modules/home/home_view.dart';
import '../modules/player/player_controller.dart';
import '../modules/player/player_view.dart';
import '../modules/watch/watch_controller.dart';

class AppRoutes {
  AppRoutes._();

  static const home = '/';
  static const player = '/player';
  static const matchDetail = '/match-detail';
}

class AppPages {
  AppPages._();

  static final pages = [
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeView(),
      binding: BindingsBuilder(() {
        Get.lazyPut<HomeController>(() => HomeController());
        Get.lazyPut<WatchController>(() => WatchController());
        Get.lazyPut<MatchesController>(() => MatchesController());
      }),
    ),
    GetPage(
      name: AppRoutes.player,
      page: () => const PlayerView(),
      binding: BindingsBuilder(() {
        final arguments = Get.arguments;
        final args = arguments is PlayerArgs
            ? arguments
            : PlayerArgs(channel: arguments as Channel, channels: [arguments]);
        Get.lazyPut<PlayerController>(() => PlayerController(args));
      }),
    ),
    GetPage(
      name: AppRoutes.matchDetail,
      page: () => const MatchDetailView(),
      binding: BindingsBuilder(() {
        final match = Get.arguments as CricketMatch;
        Get.lazyPut<MatchDetailController>(() => MatchDetailController(match));
      }),
    ),
  ];
}
