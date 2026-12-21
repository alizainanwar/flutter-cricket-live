import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../favourites/favourites_view.dart';
import '../matches/matches_view.dart';
import '../watch/watch_view.dart';
import 'home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        body: IndexedStack(
          index: controller.tabIndex.value,
          children: const [WatchView(), MatchesView(), FavouritesView()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: controller.tabIndex.value,
          onDestinationSelected: controller.changeTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.live_tv_outlined),
              selectedIcon: Icon(Icons.live_tv_rounded),
              label: 'Watch Live',
            ),
            NavigationDestination(
              icon: Icon(Icons.scoreboard_outlined),
              selectedIcon: Icon(Icons.scoreboard_rounded),
              label: 'Matches',
            ),
            NavigationDestination(
              icon: Icon(Icons.star_border_rounded),
              selectedIcon: Icon(Icons.star_rounded),
              label: 'Favourites',
            ),
          ],
        ),
      ),
    );
  }
}
