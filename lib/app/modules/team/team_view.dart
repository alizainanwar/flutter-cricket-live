import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/scores_config.dart';
import '../../data/competition.dart';
import '../../data/match_channels.dart';
import '../../data/cricket_match.dart';
import '../../data/team_library.dart';
import '../../routes/app_pages.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_channel_widgets.dart';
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
              _TeamHeader(team: controller.team, data: data),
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
                      footer: _teamFooter(match, controller.team.name),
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
                  spacing: 10,
                  runSpacing: 14,
                  children: [
                    for (final name in data.squad)
                      SizedBox(
                        width: 72,
                        child: Column(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: const BoxDecoration(
                                color: AppColors.accentSoft,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _initials(name),
                                style: const TextStyle(
                                  color: AppColors.accentDark,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                height: 1.25,
                              ),
                            ),
                          ],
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

String _initials(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  if (words.isEmpty || words.first.isEmpty) return '?';
  if (words.length == 1) return words.first[0].toUpperCase();
  return (words[0][0] + words[1][0]).toUpperCase();
}

/// Footer for a match on the team page: channels when live,
/// start time + reminder when upcoming, WON/LOST when finished.
Widget? _teamFooter(CricketMatch match, String teamName) {
  if (match.isLive) return MatchChannelsFooter(match: match);
  if (match.isUpcoming) return UpcomingMatchFooter(match: match);
  final result = teamResultLabel(match, teamName);
  if (result == null) return null;
  return Row(children: [ResultPill(label: result)]);
}

/// Solid emerald hero with flat stadium arcs, crest circle and a
/// gold star; the white stat strip overlaps its bottom edge.
/// Stats come from the recent results the API listed — the strip
/// hides itself when there are no decisive results yet.
class _TeamHeader extends StatelessWidget {
  const _TeamHeader({required this.team, this.data});

  final TeamInfo team;
  final TeamPageData? data;

  @override
  Widget build(BuildContext context) {
    final finished = data?.finishedMatches ?? const <CricketMatch>[];
    var won = 0;
    var lost = 0;
    for (final match in finished) {
      final label = teamResultLabel(match, team.name);
      if (label == 'WON') won++;
      if (label == 'LOST') lost++;
    }
    final played = won + lost;
    final showStats = played > 0;
    final winRate = showStats ? '${(won * 100 / played).round()}%' : '—';

    final hero = Container(
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(22),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Flat stadium arcs, bottom-right.
            Positioned(right: -70, bottom: -110, child: _Arc(size: 220)),
            Positioned(right: -30, bottom: -80, child: _Arc(size: 150)),
            Padding(
              padding: EdgeInsets.fromLTRB(18, 20, 18, showStats ? 44 : 20),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: TeamLogo(name: team.name, logo: team.logo, size: 64),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                team.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                  height: 1.15,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Icon(
                              Icons.star_rounded,
                              color: AppColors.amber,
                              size: 22,
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          team.country.isEmpty
                              ? 'Fixtures and results'
                              : '${team.country} · Fixtures and results',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD9F2E4),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (!showStats) return hero;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(padding: const EdgeInsets.only(bottom: 30), child: hero),
        Positioned(
          left: 14,
          right: 14,
          bottom: 0,
          child: Container(
            decoration: cardDecoration(radius: 16),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(
              children: [
                _Stat(value: '$played', label: 'PLAYED'),
                _Stat(value: '$won', label: 'WON'),
                _Stat(value: '$lost', label: 'LOST'),
                _Stat(value: winRate, label: 'WIN RATE', highlight: true),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Arc extends StatelessWidget {
  const _Arc({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x33FFFFFF), width: 14),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final String value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: highlight ? AppColors.accent : AppColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}
