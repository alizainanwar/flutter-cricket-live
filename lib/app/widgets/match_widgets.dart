import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/competition.dart';
import '../data/cricket_match.dart';
import '../routes/app_pages.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

/// Open a team's page (fixtures, results, favourite star).
void openTeam(TeamInfo team) {
  if (!team.canOpen) return;
  Get.toNamed<void>(AppRoutes.team, arguments: TeamArgs(team));
}

/// Open a competition's points table / top scorers.
void openCompetition(CompetitionArgs args) {
  if (args.slug.isEmpty) return;
  Get.toNamed<void>(AppRoutes.competition, arguments: args);
}

/// The competition a match belongs to, as navigation arguments.
CompetitionArgs? competitionArgsOf(CricketMatch match) {
  final slug = match.competitionSlug;
  if (slug == null || slug.isEmpty) return null;
  return CompetitionArgs(
    name: match.competition.isEmpty ? 'Competition' : match.competition,
    slug: slug,
    logo: match.competitionLogo,
  );
}

/// Team logo in a soft circle, with initials when the logo is
/// missing or fails to load.
class TeamLogo extends StatelessWidget {
  const TeamLogo({super.key, required this.name, this.logo, this.size = 34});

  final String name;
  final String? logo;
  final double size;

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words.first.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppColors.accentSoft,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          color: AppColors.accentDark,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    if (logo == null || logo!.isEmpty) return fallback;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.cardBorder),
      ),
      padding: EdgeInsets.all(size * 0.14),
      child: Image.network(
        logo!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : fallback,
      ),
    );
  }
}

/// Small status pill: LIVE (pulsing badge), result, or start time.
class MatchStatusPill extends StatelessWidget {
  const MatchStatusPill({super.key, required this.match});

  final CricketMatch match;

  @override
  Widget build(BuildContext context) {
    if (match.isLive) return const LiveBadge(compact: true);
    final label = match.isFinished ? 'RESULT' : formatMatchTime(match.time);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: match.isFinished ? AppColors.surfaceLight : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: match.isFinished
              ? AppColors.textSecondary
              : AppColors.accentDark,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

/// One match in the Matches list: competition, both teams with
/// scores, and the status line underneath.
class MatchCard extends StatelessWidget {
  const MatchCard({
    super.key,
    required this.match,
    required this.onTap,
    this.onTeamTap,
    this.onCompetitionTap,
    this.footer,
  });

  final CricketMatch match;
  final VoidCallback onTap;

  /// Tapping a team row opens that team. Defaults to [openTeam];
  /// pass a no-op to disable (e.g. on the team's own page rows
  /// still open the opponent, so the default is usually right).
  final void Function(TeamInfo team)? onTeamTap;

  /// Tapping the competition line / table icon opens the points
  /// table. Defaults to [openCompetition].
  final void Function(CompetitionArgs args)? onCompetitionTap;

  /// Extra block under the status line — suggested channels for a
  /// live match, start time + reminder for an upcoming one.
  final Widget? footer;

  void _teamTapped(TeamInfo team) => (onTeamTap ?? openTeam)(team);

  void _competitionTapped() {
    final args = competitionArgsOf(match);
    if (args != null) (onCompetitionTap ?? openCompetition)(args);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: cardDecoration(),
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (match.competitionLogo != null) ...[
                    TeamLogo(
                      name: match.competition,
                      logo: match.competitionLogo,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: InkWell(
                      onTap: competitionArgsOf(match) == null
                          ? null
                          : _competitionTapped,
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          match.competition.isEmpty
                              ? 'Cricket'
                              : match.competition,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (competitionArgsOf(match) != null)
                    IconButton(
                      onPressed: _competitionTapped,
                      tooltip: 'Points table',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                      icon: const Icon(
                        Icons.leaderboard_rounded,
                        color: AppColors.textMuted,
                        size: 17,
                      ),
                    ),
                  const SizedBox(width: 4),
                  MatchStatusPill(match: match),
                ],
              ),
              const SizedBox(height: 13),
              _TeamRow(
                name: match.home,
                logo: match.homeLogo,
                score: match.homeScore,
                onTap: match.homeSlug == null
                    ? null
                    : () => _teamTapped(
                        TeamInfo(
                          name: match.home,
                          slug: match.homeSlug,
                          logo: match.homeLogo,
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              _TeamRow(
                name: match.away,
                logo: match.awayLogo,
                score: match.awayScore,
                onTap: match.awaySlug == null
                    ? null
                    : () => _teamTapped(
                        TeamInfo(
                          name: match.away,
                          slug: match.awaySlug,
                          logo: match.awayLogo,
                        ),
                      ),
              ),
              if (footer != null) ...[const SizedBox(height: 12), footer!],
              if (match.displayStatusText.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: match.isLive
                        ? AppColors.accentSoft
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    match.displayStatusText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: match.isLive
                          ? AppColors.accent
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamRow extends StatelessWidget {
  const _TeamRow({required this.name, this.logo, this.score, this.onTap});

  final String name;
  final String? logo;
  final String? score;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        TeamLogo(name: name, logo: logo),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          score ?? '—',
          style: TextStyle(
            color: score == null ? AppColors.textMuted : AppColors.textPrimary,
            fontSize: 15.5,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.2,
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 2),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
            size: 18,
          ),
        ],
      ],
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: row,
      ),
    );
  }
}

/// "Today 19:30", "Tomorrow 14:00" or "23 Dec, 19:30" in local time.
String formatMatchTime(DateTime? time, {DateTime? now}) {
  if (time == null) return 'UPCOMING';
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final day = DateTime(time.year, time.month, time.day);
  final clock =
      '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Today $clock';
  if (diff == 1) return 'Tomorrow $clock';
  if (diff == -1) return 'Yesterday $clock';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${time.day} ${months[time.month - 1]}, $clock';
}
