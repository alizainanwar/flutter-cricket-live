import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/channel_library.dart';
import '../../data/competition.dart';
import '../../data/team_library.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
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
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final favouriteChannels = channels.favourites;
          final favouriteTeams = teams.favourites;
          if (favouriteChannels.isEmpty && favouriteTeams.isEmpty) {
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
                  if (favouriteTeams.isNotEmpty) ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      sliver: SliverToBoxAdapter(
                        child: SectionHeader(
                          title: 'Teams',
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
                          title: 'Channels',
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

  String _subtitle(int teamCount, int channelCount) {
    final parts = <String>[
      if (teamCount > 0) '$teamCount ${teamCount == 1 ? 'team' : 'teams'}',
      if (channelCount > 0)
        '$channelCount ${channelCount == 1 ? 'channel' : 'channels'}',
    ];
    return 'Starred ${parts.join(' and ')}';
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
