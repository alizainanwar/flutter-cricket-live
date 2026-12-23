import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/match_channels.dart';
import '../../theme/app_theme.dart';
import '../../widgets/match_channel_widgets.dart';
import '../favourites/favourites_view.dart';
import '../matches/matches_view.dart';
import '../watch/watch_view.dart';
import 'home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  /// Centre play button: jump straight into a live match's
  /// suggested channel when one is live, else the first cricket
  /// channel, else just show the Watch tab.
  void _centrePlay() {
    final watch = findWatchController();
    final channels = watch?.channels.toList() ?? const [];
    if (channels.isNotEmpty) {
      final live = findMatchesController()?.liveMatches ?? const [];
      if (live.isNotEmpty) {
        final suggested = suggestedChannels(live.first, channels);
        if (suggested.isNotEmpty) {
          openMatchChannel(suggested.first, channels, live.first);
          return;
        }
      }
      final cricket = watch!.cricketChannels;
      openPlayer(cricket.isNotEmpty ? cricket.first : channels.first, channels);
      return;
    }
    controller.changeTab(0);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        body: IndexedStack(
          index: controller.tabIndex.value,
          children: const [WatchView(), MatchesView(), FavouritesView()],
        ),
        bottomNavigationBar: _BottomNav(
          selectedIndex: controller.tabIndex.value,
          onTabSelected: controller.changeTab,
          onCentrePlay: _centrePlay,
        ),
      ),
    );
  }
}

/// White bottom bar with the centre emerald circular play button
/// from the approved design. The three tabs keep working as
/// before; the centre button is an extra shortcut, not a tab.
class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.selectedIndex,
    required this.onTabSelected,
    required this.onCentrePlay,
  });

  final int selectedIndex;
  final void Function(int index) onTabSelected;
  final VoidCallback onCentrePlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
        boxShadow: [
          BoxShadow(
            color: Color(0x140F1F2E),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _NavItem(
                  icon: Icons.live_tv_outlined,
                  selectedIcon: Icons.live_tv_rounded,
                  label: 'Watch Live',
                  selected: selectedIndex == 0,
                  onTap: () => onTabSelected(0),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: Icons.scoreboard_outlined,
                  selectedIcon: Icons.scoreboard_rounded,
                  label: 'Matches',
                  selected: selectedIndex == 1,
                  onTap: () => onTabSelected(1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('centre-play-button'),
                    onTap: onCentrePlay,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x33059669),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: AppColors.onAccent,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _NavItem(
                  icon: Icons.star_border_rounded,
                  selectedIcon: Icons.star_rounded,
                  label: 'Favourites',
                  selected: selectedIndex == 2,
                  onTap: () => onTabSelected(2),
                ),
              ),
              // Balances the centre button so it sits in the middle.
              const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colour = selected ? AppColors.accentDark : AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? selectedIcon : icon, color: colour, size: 24),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colour,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
