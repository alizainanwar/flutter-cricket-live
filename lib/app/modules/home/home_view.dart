import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../widgets/common_widgets.dart';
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
          children: const [
            WatchView(),
            _ComingSoon(
              icon: Icons.scoreboard_rounded,
              title: 'Live scores are coming',
              message:
                  'Match cards and the full live scorecard land here '
                  'in the next update.',
            ),
            _ComingSoon(
              icon: Icons.star_rounded,
              title: 'Your favourites will live here',
              message:
                  'Star a channel or a team and it will show up on '
                  'this tab for one-tap access.',
            ),
          ],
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

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StateMessage(icon: icon, title: title, message: message),
      ),
    );
  }
}
