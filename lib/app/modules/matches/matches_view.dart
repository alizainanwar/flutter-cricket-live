import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/scores_config.dart';
import '../../data/cricket_match.dart';
import '../../routes/app_pages.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_channel_widgets.dart';
import '../../widgets/match_widgets.dart';
import 'matches_controller.dart';

class MatchesView extends GetView<MatchesController> {
  const MatchesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) return const _LoadingState();
          if (controller.hasError.value) {
            return StateMessage(
              icon: Icons.wifi_off_rounded,
              title: 'Scores could not load',
              message:
                  'Check your internet connection and try again. '
                  'Live scores refresh on their own every '
                  '${ScoresConfig.refreshInterval.inSeconds} seconds.',
              actionLabel: 'Try again',
              onAction: controller.load,
            );
          }
          return _MatchList(controller: controller);
        }),
      ),
    );
  }
}

class _MatchList extends StatelessWidget {
  const _MatchList({required this.controller});

  final MatchesController controller;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.load,
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _Header(controller: controller)),
              Obx(() {
                final filter = controller.selectedFilter.value;
                final sections = <(String, List<CricketMatch>)>[
                  if (filter == 'All' || filter == 'Live')
                    (
                      'Abhi live hai — kis channel par?',
                      controller.liveMatches,
                    ),
                  if (filter == 'All' || filter == 'Upcoming')
                    (
                      'Aaj ke matches — kab start honge?',
                      controller.upcomingMatches,
                    ),
                  if (filter == 'All' || filter == 'Results')
                    ('Recent results', controller.finishedMatches),
                ].where((section) => section.$2.isNotEmpty).toList();

                if (sections.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: StateMessage(
                      icon: Icons.scoreboard_rounded,
                      title: filter == 'Live'
                          ? 'No match is live right now'
                          : 'No matches here yet',
                      message: filter == 'Live'
                          ? 'When a match starts it will appear here with '
                                'the live score. Pull down to check again.'
                          : 'Pull down to refresh — new fixtures and '
                                'results land here as they come in.',
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                  sliver: SliverList.list(
                    children: [
                      for (final (title, matches) in sections) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 14, bottom: 12),
                          child: SectionHeader(
                            title: title,
                            trailing:
                                '${matches.length} '
                                '${matches.length == 1 ? 'match' : 'matches'}',
                          ),
                        ),
                        for (final match in matches)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: MatchCard(
                              match: match,
                              footer: match.isLive
                                  ? MatchChannelsFooter(match: match)
                                  : match.isUpcoming
                                  ? UpcomingMatchFooter(match: match)
                                  : null,
                              onTap: () => Get.toNamed<void>(
                                AppRoutes.matchDetail,
                                arguments: match,
                              ),
                            ),
                          ),
                      ],
                      const Padding(
                        padding: EdgeInsets.only(top: 6, bottom: 18),
                        child: Text(
                          ScoresConfig.attribution,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final MatchesController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.royal,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.scoreboard_rounded,
                  color: AppColors.onAccent,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Matches',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Live scores, fixtures and results',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Obx(
                () => controller.liveMatches.isEmpty
                    ? const SizedBox.shrink()
                    : const LiveBadge(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Obx(() {
            final selected = controller.selectedFilter.value;
            return SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: MatchesController.filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = MatchesController.filters[index];
                  return CategoryChip(
                    label: filter,
                    selected: filter == selected,
                    onTap: () => controller.selectFilter(filter),
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.accent),
          SizedBox(height: 18),
          Text(
            'Loading live scores...',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
