import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/channel_library.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../watch/watch_view.dart';

/// Starred channels for one-tap access. Favourite teams join this
/// tab with the Matches work.
class FavouritesView extends StatelessWidget {
  const FavouritesView({super.key});

  ChannelLibrary get _library => Get.isRegistered<ChannelLibrary>()
      ? Get.find<ChannelLibrary>()
      : Get.put(ChannelLibrary(), permanent: true);

  @override
  Widget build(BuildContext context) {
    final library = _library;
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final favourites = library.favourites;
          if (favourites.isEmpty) {
            return const StateMessage(
              icon: Icons.star_border_rounded,
              title: 'No favourite channels yet',
              message:
                  'Tap the star on any channel and it will show up '
                  'here for one-tap access.',
            );
          }
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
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
                        '${favourites.length} starred '
                        '${favourites.length == 1 ? 'channel' : 'channels'}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 240,
                    mainAxisExtent: 196,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: favourites.length,
                  itemBuilder: (context, index) {
                    final channel = favourites[index];
                    return ChannelCard(
                      channel: channel,
                      isFavourite: true,
                      onFavouriteTap: () => library.toggleFavourite(channel),
                      onTap: () => openPlayer(channel, favourites.toList()),
                    );
                  },
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
