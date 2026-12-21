import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/scores_config.dart';
import '../../data/competition.dart';
import '../../data/cricket_match.dart';
import '../../data/team_library.dart';
import '../../routes/app_pages.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_widgets.dart';
import 'team_controller.dart';

/// A team's page: header with favourite star, live match,
/// upcoming fixtures, recent results and squad when available.
class TeamView extends GetView<TeamController> {
  const TeamView({super.key, String? tag}) : _tag = tag;

  final String? _tag;

  /// Controller tag (the team slug) so stacked team pages each
  /// keep their own controller.
  @override
  String? get tag => _tag;

  TeamLibrary get _library => Get.isRegistered<TeamLibrary>()
      ? Get.find<TeamLibrary>()
      : Get.put(TeamLibrary(), permanent: true);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Text(
            controller.team.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: [
          Obx(() {
            final team = controller.team;
            return FavouriteStar(
              isFavourite: _library.isFavourite(team),
              onTap: () => _library.toggleFavourite(team),
              size: 26,
            );
          }),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            );
          }
          if (controller.hasError.value) {
            return StateMessage(
              icon: Icons.wifi_off_rounded,
              title: 'Team could not load',
              message:
                  'Check your internet connection and try again. '
                  'Fixtures and results will appear here.',
              actionLabel: 'Try again',
              onAction: controller.load,
            );
          }
          return _TeamBody(controller: controller);
        }),
      ),
    );
  }
}

class _TeamBody extends StatelessWidget {
  const _TeamBody({required this.controller});

  final TeamController controller;

  @override
  Widget build(BuildContext context) {
    final data = controller.data.value;
    final sections = <(String, List<CricketMatch>)>[
      if (data != null && data.liveMatches.isNotEmpty)
        ('Live now', data.liveMatches),
      if (data != null && data.upcomingMatches.isNotEmpty)
        ('Upcoming fixtures', data.upcomingMatches),
      if (data != null && data.finishedMatches.isNotEmpty)
        ('Recent results', data.finishedMatches),
    ];
    return RefreshIndicator(
      onRefresh: controller.load,
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _TeamHeader(team: controller.team),
              if (sections.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 28),
                  child: StateMessage(
                    icon: Icons.sports_cricket_rounded,
                    title: 'No matches listed yet',
                    message:
                        'Fixtures and results for this team will '
                        'appear here as they are announced. Pull '
                        'down to check again.',
                  ),
                ),
              for (final (title, matches) in sections) ...[
                const SizedBox(height: 22),
                SectionHeader(
                  title: title,
                  trailing:
                      '${matches.length} '
                      '${matches.length == 1 ? 'match' : 'matches'}',
                ),
                const SizedBox(height: 12),
                for (final match in matches)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MatchCard(
                      match: match,
                      onTap: () => Get.toNamed<void>(
                        AppRoutes.matchDetail,
                        arguments: match,
                      ),
                      // Tapping this same team again does nothing;
                      // the opponent still opens.
                      onTeamTap: (team) {
                        if (team.slug != controller.team.slug) {
                          openTeam(team);
                        }
                      },
                    ),
                  ),
              ],
              if (data != null && data.squad.isNotEmpty) ...[
                const SizedBox(height: 22),
                SectionHeader(
                  title: 'Squad',
                  trailing: '${data.squad.length} players',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final name in data.squad)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const Padding(
                padding: EdgeInsets.only(top: 22),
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
        ),
      ),
    );
  }
}

class _TeamHeader extends StatelessWidget {
  const _TeamHeader({required this.team});

  final TeamInfo team;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(radius: 20),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Row(
        children: [
          TeamLogo(name: team.name, logo: team.logo, size: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  team.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  team.country.isEmpty
                      ? 'Fixtures and results'
                      : '${team.country} · Fixtures and results',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
