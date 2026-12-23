import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/channel_library.dart';
import '../../data/cricket_match.dart';
import '../../data/match_channels.dart';
import '../../data/reminder_library.dart';
import '../../data/competition.dart';
import '../../data/team_library.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/match_channel_widgets.dart';
import '../../widgets/match_widgets.dart';
import '../watch/watch_view.dart';

/// Starred teams and channels for one-tap access.
class FavouritesView extends StatelessWidget {
  const FavouritesView({super.key});

  ChannelLibrary get _channels => Get.isRegistered<ChannelLibrary>()
      ? Get.find<ChannelLibrary>()
      : Get.put(ChannelLibrary(), permanent: true);

  TeamLibrary get _teams => Get.isRegistered<TeamLibrary>()
      ? Get.find<TeamLibrary>()
      : Get.put(TeamLibrary(), permanent: true);

  @override
  Widget build(BuildContext context) {
    final channels = _channels;
    final teams = _teams;
    final reminders = findReminderLibrary();
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final favouriteChannels = channels.favourites;
          final favouriteTeams = teams.favourites;
          final matchReminders = reminders.reminders;
          if (favouriteChannels.isEmpty &&
              favouriteTeams.isEmpty &&
              matchReminders.isEmpty) {
            return const StateMessage(
              icon: Icons.star_border_rounded,
              title: 'No favourites yet',
              message:
                  'Tap the star on any channel or team and it '
                  'will show up here for one-tap access.',
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Favourites',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _subtitle(
                              favouriteTeams.length,
                              favouriteChannels.length,
                              matchReminders.length,
                            ),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (matchReminders.isNotEmpty) ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      sliver: SliverToBoxAdapter(
                        child: SectionHeader(
                          title: 'Mere reminders',
                          trailing:
                              '${matchReminders.length} '
                              '${matchReminders.length == 1 ? 'match' : 'matches'}',
                          color: AppColors.royal,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      sliver: SliverList.list(
                        children: [
                          for (final reminder in matchReminders)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ReminderCard(
                                reminder: reminder,
                                onRemove: () => reminders.remove(reminder.key),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (favouriteTeams.isNotEmpty) ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      sliver: SliverToBoxAdapter(
                        child: SectionHeader(
                          title: 'Your teams',
                          trailing:
                              '${favouriteTeams.length} '
                              '${favouriteTeams.length == 1 ? 'team' : 'teams'}',
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      sliver: SliverList.list(
                        children: [
                          for (final team in favouriteTeams)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _FavouriteTeamCard(
                                team: team,
                                onTap: () => openTeam(team),
                                onFavouriteTap: () =>
                                    teams.toggleFavourite(team),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (favouriteChannels.isNotEmpty) ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      sliver: SliverToBoxAdapter(
                        child: SectionHeader(
                          title: 'Favourite channels',
                          trailing:
                              '${favouriteChannels.length} '
                              '${favouriteChannels.length == 1 ? 'channel' : 'channels'}',
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      sliver: SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 240,
                              mainAxisExtent: 196,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                            ),
                        itemCount: favouriteChannels.length,
                        itemBuilder: (context, index) {
                          final channel = favouriteChannels[index];
                          return ChannelCard(
                            channel: channel,
                            isFavourite: true,
                            onFavouriteTap: () =>
                                channels.toggleFavourite(channel),
                            onTap: () =>
                                openPlayer(channel, favouriteChannels.toList()),
                          );
                        },
                      ),
                    ),
                  ] else
                    const SliverPadding(
                      padding: EdgeInsets.only(bottom: 24),
                      sliver: SliverToBoxAdapter(child: SizedBox.shrink()),
                    ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  String _subtitle(int teamCount, int channelCount, int reminderCount) {
    final parts = <String>[
      if (teamCount > 0) '$teamCount ${teamCount == 1 ? 'team' : 'teams'}',
      if (channelCount > 0)
        '$channelCount ${channelCount == 1 ? 'channel' : 'channels'}',
      if (reminderCount > 0)
        '$reminderCount ${reminderCount == 1 ? 'reminder' : 'reminders'}',
    ];
    return parts.isEmpty
        ? 'Your teams & channels'
        : '${parts.join(' · ')} saved';
  }
}

class _FavouriteTeamCard extends StatelessWidget {
  const _FavouriteTeamCard({
    required this.team,
    required this.onTap,
    required this.onFavouriteTap,
  });

  final TeamInfo team;
  final VoidCallback onTap;
  final VoidCallback onFavouriteTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: cardDecoration(radius: 16),
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            children: [
              TeamLogo(name: team.name, logo: team.logo, size: 44),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      team.country.isEmpty
                          ? 'Fixtures and results'
                          : '${team.country} · Fixtures and results',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    _NextMatchStrip(team: team),
                  ],
                ),
              ),
              FavouriteStar(isFavourite: true, onTap: onFavouriteTap),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Next match vs India · Kal 7:00 PM" strip on a favourite team
/// card, from the shared matches list when it is loaded.
class _NextMatchStrip extends StatelessWidget {
  const _NextMatchStrip({required this.team});

  final TeamInfo team;

  @override
  Widget build(BuildContext context) {
    final matches = findMatchesController();
    if (matches == null) return const SizedBox.shrink();
    return Obx(() {
      CricketMatch? next;
      for (final match in [
        ...matches.liveMatches,
        ...matches.upcomingMatches,
      ]) {
        final isTeam =
            (team.slug != null &&
                (match.homeSlug == team.slug || match.awaySlug == team.slug)) ||
            match.home.toLowerCase() == team.name.toLowerCase() ||
            match.away.toLowerCase() == team.name.toLowerCase();
        if (isTeam) {
          next = match;
          break;
        }
      }
      if (next == null) return const SizedBox.shrink();
      final opponent = next.home.toLowerCase() == team.name.toLowerCase()
          ? next.away
          : next.home;
      final label = next.isLive
          ? 'Live now vs $opponent'
          : 'Next match vs $opponent · ${formatStartCountdown(next.time)}';
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: next.isLive ? AppColors.liveSoft : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              Icon(
                next.isLive
                    ? Icons.live_tv_rounded
                    : Icons.calendar_month_rounded,
                color: next.isLive ? AppColors.live : AppColors.textSecondary,
                size: 15,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: next.isLive
                        ? AppColors.live
                        : AppColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

/// One saved reminder in "Mere reminders".
class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.reminder, required this.onRemove});

  final MatchReminder reminder;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final time = reminder.time;
    return Container(
      decoration: cardDecoration(radius: 16),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.royalSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: AppColors.royal,
              size: 21,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (reminder.competition.isNotEmpty) reminder.competition,
                    formatStartCountdown(time),
                    if (time != null) formatClock12h(time),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.royalDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            tooltip: 'Remove reminder',
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
