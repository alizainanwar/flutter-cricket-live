import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/channel.dart';
import '../../routes/app_pages.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'watch_controller.dart';

class WatchView extends GetView<WatchController> {
  const WatchView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) return const _LoadingState();
          if (controller.hasError.value) {
            return StateMessage(
              icon: Icons.wifi_off_rounded,
              title: 'Channels could not load',
              message:
                  'Check your internet connection and try again. '
                  'The channel list refreshes from the public playlist '
                  'every time the app starts.',
              actionLabel: 'Try again',
              onAction: controller.load,
            );
          }
          return _ChannelList(controller: controller);
        }),
      ),
    );
  }
}

class _ChannelList extends StatelessWidget {
  const _ChannelList({required this.controller});

  final WatchController controller;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.load,
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _Header(controller: controller)),
          Obx(() {
            final visible = controller.visibleChannels;
            if (visible.isEmpty) {
              return const SliverFillRemaining(
                hasScrollBody: false,
                child: StateMessage(
                  icon: Icons.search_off_rounded,
                  title: 'No channel found',
                  message:
                      'Nothing matches your search. Try a shorter name, '
                      'like "PTV" or "Willow".',
                ),
              );
            }
            final searching = controller.query.value.trim().isNotEmpty;
            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: SectionHeader(
                        title: searching ? 'Search results' : 'All channels',
                        trailing: '${visible.length} channels',
                      ),
                    ),
                  ),
                  SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 240,
                          mainAxisExtent: 196,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final channel = visible[index];
                      return ChannelCard(
                        channel: channel,
                        onTap: () => _openPlayer(channel),
                      );
                    },
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  void _openPlayer(Channel channel) {
    Get.toNamed(AppRoutes.player, arguments: channel);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final WatchController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.sports_cricket_rounded,
                  color: Color(0xFF052E16),
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cricket Live',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Live matches, live channels',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const LiveBadge(),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            onChanged: controller.onSearchChanged,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Search channels — PTV Sports, Willow...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Obx(() {
            final cricket = controller.cricketChannels.length;
            return Text(
              '$cricket cricket channels up front, '
              '${controller.channels.length} in total. '
              'Pull down to refresh the list.',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            );
          }),
          const SizedBox(height: 8),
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
            'Loading live channels...',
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
