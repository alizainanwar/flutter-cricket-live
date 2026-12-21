import 'package:flutter/material.dart';

import '../data/cricket_match.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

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
        color: AppColors.surfaceLight,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          color: AppColors.accent,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    if (logo == null || logo!.isEmpty) return fallback;
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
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
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textSecondary,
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
  const MatchCard({super.key, required this.match, required this.onTap});

  final CricketMatch match;
  final VoidCallback onTap;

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
                    child: Text(
                      match.competition.isEmpty ? 'Cricket' : match.competition,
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
                  const SizedBox(width: 8),
                  MatchStatusPill(match: match),
                ],
              ),
              const SizedBox(height: 13),
              _TeamRow(
                name: match.home,
                logo: match.homeLogo,
                score: match.homeScore,
              ),
              const SizedBox(height: 10),
              _TeamRow(
                name: match.away,
                logo: match.awayLogo,
                score: match.awayScore,
              ),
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
                        ? AppColors.accentDark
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
  const _TeamRow({required this.name, this.logo, this.score});

  final String name;
  final String? logo;
  final String? score;

  @override
  Widget build(BuildContext context) {
    return Row(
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
      ],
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
