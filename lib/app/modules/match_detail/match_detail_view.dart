import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/scores_config.dart';
import '../../data/competition.dart';
import '../../data/cricket_match.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_channel_widgets.dart';
import '../../widgets/match_widgets.dart';
import 'match_detail_controller.dart';

class MatchDetailView extends GetView<MatchDetailController> {
  const MatchDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final competition = controller.currentMatch.competition;
          return Text(
            competition.isEmpty ? 'Match' : competition,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }),
        actions: [
          Obx(() {
            final args = competitionArgsOf(controller.currentMatch);
            if (args == null) return const SizedBox.shrink();
            return IconButton(
              onPressed: () => openCompetition(args),
              tooltip: 'Points table',
              icon: const Icon(Icons.leaderboard_rounded),
            );
          }),
          IconButton(
            onPressed: controller.load,
            tooltip: 'Refresh score',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.hasError.value) {
            return StateMessage(
              icon: Icons.wifi_off_rounded,
              title: 'Scorecard could not load',
              message:
                  'Check your internet connection and try again. '
                  'The score refreshes on its own while the match '
                  'is live.',
              actionLabel: 'Try again',
              onAction: controller.load,
            );
          }
          return _DetailBody(controller: controller);
        }),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.controller});

  final MatchDetailController controller;

  @override
  Widget build(BuildContext context) {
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
              Obx(() => _ScoreHeader(match: controller.currentMatch)),
              Obx(() {
                final match = controller.currentMatch;
                if (match.isFinished) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Container(
                    decoration: cardDecoration(radius: 18),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.live_tv_rounded,
                              color: AppColors.accent,
                              size: 19,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Kis channel par dekhen?',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (match.isUpcoming)
                          UpcomingMatchFooter(match: match)
                        else
                          MatchChannelsFooter(match: match),
                      ],
                    ),
                  ),
                );
              }),
              Obx(() {
                if (controller.isLoading.value) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 36),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.accent),
                    ),
                  );
                }
                final detail = controller.detail.value;
                if (detail == null ||
                    (detail.summary.isEmpty &&
                        detail.overs.isEmpty &&
                        detail.innings.isEmpty)) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 28),
                    child: StateMessage(
                      icon: Icons.sports_cricket_rounded,
                      title: controller.currentMatch.isUpcoming
                          ? 'Match has not started yet'
                          : 'Scorecard not available',
                      message: controller.currentMatch.isUpcoming
                          ? 'Starts ${formatMatchTime(controller.currentMatch.time)}. '
                                'The scorecard will appear here once '
                                'the first ball is bowled.'
                          : 'Detailed scoring is not available for '
                                'this match yet. Pull down to check '
                                'again.',
                    ),
                  );
                }
                return _Scorecard(controller: controller, detail: detail);
              }),
              const Padding(
                padding: EdgeInsets.only(top: 20),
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

/// Big score card at the top: both teams, scores, status line.
class _ScoreHeader extends StatelessWidget {
  const _ScoreHeader({required this.match});

  final CricketMatch match;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(radius: 20),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  match.country.isEmpty
                      ? formatMatchTime(match.time)
                      : '${match.country} · ${formatMatchTime(match.time)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MatchStatusPill(match: match),
            ],
          ),
          const SizedBox(height: 16),
          _HeaderTeamRow(
            name: match.home,
            logo: match.homeLogo,
            score: match.homeScore,
            slug: match.homeSlug,
          ),
          const SizedBox(height: 14),
          _HeaderTeamRow(
            name: match.away,
            logo: match.awayLogo,
            score: match.awayScore,
            slug: match.awaySlug,
          ),
          if (match.displayStatusText.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: match.isLive
                    ? AppColors.accentSoft
                    : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                match.displayStatusText,
                style: TextStyle(
                  color: match.isLive
                      ? AppColors.accent
                      : AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderTeamRow extends StatelessWidget {
  const _HeaderTeamRow({required this.name, this.logo, this.score, this.slug});

  final String name;
  final String? logo;
  final String? score;
  final String? slug;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        TeamLogo(name: name, logo: logo, size: 44),
        const SizedBox(width: 13),
        Expanded(
          child: Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          score ?? '—',
          style: TextStyle(
            color: score == null ? AppColors.textMuted : AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.3,
          ),
        ),
        if (slug != null) ...[
          const SizedBox(width: 2),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
            size: 20,
          ),
        ],
      ],
    );
    if (slug == null) return row;
    return InkWell(
      onTap: () => openTeam(TeamInfo(name: name, slug: slug, logo: logo)),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: row,
      ),
    );
  }
}

/// Innings summary + tabs + over-by-over / full scorecard.
class _Scorecard extends StatelessWidget {
  const _Scorecard({required this.controller, required this.detail});

  final MatchDetailController controller;
  final MatchDetail detail;

  @override
  Widget build(BuildContext context) {
    // Tabs follow whichever innings data the API gave us.
    final tabTitles = detail.innings.isNotEmpty
        ? detail.innings.map((i) => i.title).toList()
        : detail.overs.map((o) => o.team).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_recentBalls(detail).isNotEmpty) ...[
          const SizedBox(height: 22),
          const SectionHeader(title: 'Recent balls'),
          const SizedBox(height: 12),
          Container(
            decoration: cardDecoration(radius: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final ball in _recentBalls(detail))
                  _BallChip(label: ball, large: true),
              ],
            ),
          ),
        ],
        if (detail.summary.isNotEmpty) ...[
          const SizedBox(height: 22),
          const SectionHeader(title: 'Innings summary'),
          const SizedBox(height: 12),
          for (final summary in detail.summary)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SummaryRow(summary: summary),
            ),
        ],
        if (tabTitles.length > 1) ...[
          const SizedBox(height: 10),
          Obx(() {
            final selected = controller.selectedInnings.value;
            // Side by side so both innings are always one tap away,
            // even with long team names on a small phone.
            return Row(
              children: [
                for (var index = 0; index < tabTitles.length; index++) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: CategoryChip(
                      key: ValueKey('innings-tab-$index'),
                      label: tabTitles[index],
                      selected: index == selected,
                      onTap: () => controller.selectInnings(index),
                    ),
                  ),
                ],
              ],
            );
          }),
        ],
        Obx(() {
          final index = controller.selectedInnings.value;
          final innings = detail.innings.isEmpty
              ? null
              : detail.innings[index.clamp(0, detail.innings.length - 1)];
          final overs = detail.overs.isEmpty
              ? null
              : detail.overs[index.clamp(0, detail.overs.length - 1)];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (innings != null) _InningsTables(innings: innings),
              if (overs != null) _OversSection(overs: overs),
            ],
          );
        }),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.summary});

  final InningsSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(radius: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          TeamLogo(name: summary.team, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              summary.team,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                summary.scoreText,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (summary.overs != null)
                Text(
                  '${summary.overs} overs',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Runs-per-over bars plus the over-by-over list, latest first.
class _OversSection extends StatelessWidget {
  const _OversSection({required this.overs});

  final InningsOvers overs;

  @override
  Widget build(BuildContext context) {
    final best = overs.bestOverRuns == 0 ? 1 : overs.bestOverRuns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        SectionHeader(
          title: 'Runs per over',
          trailing: '${overs.overs.length} overs',
        ),
        const SizedBox(height: 12),
        Container(
          decoration: cardDecoration(radius: 16),
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
          child: SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: overs.overs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 5),
              itemBuilder: (context, index) {
                final over = overs.overs[index];
                final height = 12 + 46 * (over.runs / best);
                return SizedBox(
                  width: 22,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${over.runs}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 14,
                        height: height,
                        decoration: BoxDecoration(
                          color: over.runs >= 10
                              ? AppColors.amber
                              : AppColors.accent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${over.over}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeader(title: 'Over by over'),
        const SizedBox(height: 12),
        for (final over in overs.overs.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _OverRow(over: over),
          ),
      ],
    );
  }
}

class _OverRow extends StatelessWidget {
  const _OverRow({required this.over});

  final OverDetail over;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(radius: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              'Over ${over.over}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: over.balls.isEmpty
                ? const Text('—', style: TextStyle(color: AppColors.textMuted))
                : Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (final ball in over.balls) _BallChip(label: ball),
                    ],
                  ),
          ),
          const SizedBox(width: 10),
          Text(
            '${over.runs} runs',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

/// The last balls bowled in the latest innings, oldest first.
List<String> _recentBalls(MatchDetail detail) {
  if (detail.overs.isEmpty) return const [];
  final balls = detail.overs.last.overs.expand((over) => over.balls).toList();
  if (balls.isEmpty) return const [];
  return balls.length <= 12 ? balls : balls.sublist(balls.length - 12);
}

class _BallChip extends StatelessWidget {
  const _BallChip({required this.label, this.large = false});

  final String label;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final isWicket = label == 'W';
    final isBoundary = label == '4' || label == '6';
    final isExtra = !isWicket && label.contains(RegExp(r'[A-Z]'));
    return Container(
      constraints: BoxConstraints(minWidth: large ? 34 : 24),
      padding: EdgeInsets.symmetric(
        horizontal: large ? 8 : 5,
        vertical: large ? 8 : 4,
      ),
      decoration: BoxDecoration(
        color: isWicket
            ? AppColors.live
            : isBoundary
            ? AppColors.accent
            : isExtra
            ? AppColors.amber
            : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isWicket || isBoundary
              ? AppColors.onAccent
              : isExtra
              ? const Color(0xFF451A03)
              : AppColors.textSecondary,
          fontSize: large ? 13 : 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Full batting + bowling tables, when the API provides them.
class _InningsTables extends StatelessWidget {
  const _InningsTables({required this.innings});

  final Innings innings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (innings.batting.isNotEmpty) ...[
          const SizedBox(height: 22),
          const SectionHeader(title: 'Batting'),
          const SizedBox(height: 12),
          Container(
            decoration: cardDecoration(radius: 16),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              children: [
                const _TableHeader(
                  first: 'Batter',
                  columns: ['R', 'B', '4s', '6s', 'SR'],
                ),
                for (final entry in innings.batting) _BattingRow(entry: entry),
                if (innings.extras != null)
                  _TotalRow(label: 'Extras', value: innings.extras!),
                if (innings.totalText.isNotEmpty)
                  _TotalRow(label: 'Total', value: innings.totalText),
              ],
            ),
          ),
        ],
        if (innings.bowling.isNotEmpty) ...[
          const SizedBox(height: 22),
          const SectionHeader(title: 'Bowling'),
          const SizedBox(height: 12),
          Container(
            decoration: cardDecoration(radius: 16),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              children: [
                const _TableHeader(
                  first: 'Bowler',
                  columns: ['O', 'M', 'R', 'W', 'Econ'],
                ),
                for (final entry in innings.bowling) _BowlingRow(entry: entry),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.first, required this.columns});

  final String first;
  final List<String> columns;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: AppColors.textMuted,
      fontSize: 11,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.4,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(first.toUpperCase(), style: style)),
          for (final column in columns)
            SizedBox(
              width: 38,
              child: Text(column, textAlign: TextAlign.right, style: style),
            ),
        ],
      ),
    );
  }
}

class _NumberCells extends StatelessWidget {
  const _NumberCells({required this.values, this.boldFirst = true});

  final List<String> values;
  final bool boldFirst;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < values.length; i++)
          SizedBox(
            width: 38,
            child: Text(
              values[i],
              textAlign: TextAlign.right,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12.5,
                fontWeight: i == 0 && boldFirst
                    ? FontWeight.w900
                    : FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _BattingRow extends StatelessWidget {
  const _BattingRow({required this.entry});

  final BattingEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.isOut ? entry.name : '${entry.name} *',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (entry.dismissal.isNotEmpty)
                  Text(
                    entry.dismissal,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
              ],
            ),
          ),
          _NumberCells(
            values: [
              entry.runs,
              entry.balls,
              entry.fours,
              entry.sixes,
              entry.strikeRate,
            ],
          ),
        ],
      ),
    );
  }
}

class _BowlingRow extends StatelessWidget {
  const _BowlingRow({required this.entry});

  final BowlingEntry entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _NumberCells(
            boldFirst: false,
            values: [
              entry.overs,
              entry.maidens,
              entry.runs,
              entry.wickets,
              entry.economy,
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
