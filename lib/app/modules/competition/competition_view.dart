import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/scores_config.dart';
import '../../data/competition.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_widgets.dart';
import 'competition_controller.dart';

/// A competition's points table and top run scorers. Plenty of
/// cricket competitions publish neither through the API — those
/// get a clean empty state instead of an error.
class CompetitionView extends GetView<CompetitionController> {
  const CompetitionView({super.key, String? tag}) : _tag = tag;

  final String? _tag;

  /// Controller tag (the competition slug).
  @override
  String? get tag => _tag;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          controller.args.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            onPressed: controller.load,
            tooltip: 'Refresh table',
            icon: const Icon(Icons.refresh_rounded),
          ),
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
              title: 'Table could not load',
              message:
                  'Check your internet connection and try again. '
                  'The points table will appear here.',
              actionLabel: 'Try again',
              onAction: controller.load,
            );
          }
          return _CompetitionBody(controller: controller);
        }),
      ),
    );
  }
}

class _CompetitionBody extends StatelessWidget {
  const _CompetitionBody({required this.controller});

  final CompetitionController controller;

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
              _CompetitionHeader(args: controller.args),
              const SizedBox(height: 16),
              Obx(() {
                final selected = controller.selectedTab.value;
                return Row(
                  children: [
                    Expanded(
                      child: CategoryChip(
                        label: 'Points table',
                        selected: selected == 0,
                        onTap: () => controller.selectTab(0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CategoryChip(
                        label: 'Top scorers',
                        selected: selected == 1,
                        onTap: () => controller.selectTab(1),
                      ),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 16),
              Obx(() {
                if (controller.selectedTab.value == 0) {
                  final rows = controller.standings;
                  if (rows.isEmpty) {
                    return const _EmptyTable(
                      icon: Icons.leaderboard_rounded,
                      title: 'No points table yet',
                      message:
                          'A points table is not published for '
                          'this competition yet. Match scores are '
                          'still live in the Matches tab.',
                    );
                  }
                  return _StandingsTable(rows: rows);
                }
                final scorers = controller.topScorers;
                if (scorers.isEmpty) {
                  return const _EmptyTable(
                    icon: Icons.sports_cricket_rounded,
                    title: 'No top scorers yet',
                    message:
                        'Top run scorers are not published for '
                        'this competition yet. They will appear '
                        'here once available.',
                  );
                }
                return _TopScorersList(scorers: scorers);
              }),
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

class _CompetitionHeader extends StatelessWidget {
  const _CompetitionHeader({required this.args});

  final CompetitionArgs args;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(radius: 20),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Row(
        children: [
          TeamLogo(name: args.name, logo: args.logo, size: 56),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  args.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Points table and top scorers',
                  style: TextStyle(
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

class _EmptyTable extends StatelessWidget {
  const _EmptyTable({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(radius: 18),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: StateMessage(icon: icon, title: title, message: message),
    );
  }
}

/// Points table: position, team, then P / W / L / Pts and net
/// run rate when there is room for it.
class _StandingsTable extends StatelessWidget {
  const _StandingsTable({required this.rows});

  final List<StandingRow> rows;

  @override
  Widget build(BuildContext context) {
    final showNrr =
        MediaQuery.sizeOf(context).width >= 380 &&
        rows.any((row) => row.netRunRate != null);
    return Container(
      decoration: cardDecoration(radius: 18),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Column(
        children: [
          _TableHeaderRow(showNrr: showNrr),
          for (var i = 0; i < rows.length; i++)
            _StandingRowView(
              row: rows[i],
              showNrr: showNrr,
              // Top of the table gets the accent treatment.
              highlighted: i == 0,
            ),
        ],
      ),
    );
  }
}

const _headerStyle = TextStyle(
  color: AppColors.textMuted,
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 0.4,
);

class _TableHeaderRow extends StatelessWidget {
  const _TableHeaderRow({required this.showNrr});

  final bool showNrr;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const SizedBox(width: 30, child: Text('#', style: _headerStyle)),
          const Expanded(child: Text('TEAM', style: _headerStyle)),
          for (final label in ['P', 'W', 'L', 'PTS'])
            SizedBox(
              width: label == 'PTS' ? 40 : 30,
              child: Text(
                label,
                textAlign: TextAlign.right,
                style: _headerStyle,
              ),
            ),
          if (showNrr)
            const SizedBox(
              width: 56,
              child: Text(
                'NRR',
                textAlign: TextAlign.right,
                style: _headerStyle,
              ),
            ),
        ],
      ),
    );
  }
}

class _StandingRowView extends StatelessWidget {
  const _StandingRowView({
    required this.row,
    required this.showNrr,
    required this.highlighted,
  });

  final StandingRow row;
  final bool showNrr;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: highlighted ? AppColors.accent : AppColors.surfaceLight,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '${row.position}',
                style: TextStyle(
                  color: highlighted
                      ? const Color(0xFF052E16)
                      : AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          TeamLogo(name: row.team.name, logo: row.team.logo, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              row.team.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final value in [row.played, row.won, row.lost])
            SizedBox(
              width: 30,
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          SizedBox(
            width: 40,
            child: Text(
              row.points,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          if (showNrr)
            SizedBox(
              width: 56,
              child: Text(
                row.netRunRate ?? '—',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
    if (!row.team.canOpen) return content;
    return InkWell(
      onTap: () => openTeam(row.team),
      borderRadius: BorderRadius.circular(10),
      child: content,
    );
  }
}

class _TopScorersList extends StatelessWidget {
  const _TopScorersList({required this.scorers});

  final List<TopScorer> scorers;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final scorer in scorers)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TopScorerCard(scorer: scorer),
          ),
      ],
    );
  }
}

class _TopScorerCard extends StatelessWidget {
  const _TopScorerCard({required this.scorer});

  final TopScorer scorer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDecoration(radius: 16),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: scorer.rank == 1
                  ? AppColors.amber
                  : AppColors.surfaceLight,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '${scorer.rank}',
              style: TextStyle(
                color: scorer.rank == 1
                    ? const Color(0xFF451A03)
                    : AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scorer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (scorer.detailLine.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    scorer.detailLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                scorer.runs,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const Text(
                'runs',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
