import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'player_controller.dart';

class PlayerView extends GetView<PlayerController> {
  const PlayerView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final fullscreen = controller.isFullscreen.value;
      return PopScope(
        // Back first leaves fullscreen, only then leaves the player.
        canPop: !fullscreen,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && fullscreen) controller.toggleFullscreen();
        },
        child: fullscreen
            ? Scaffold(
                backgroundColor: Colors.black,
                body: _PlayerStage(controller: controller, fullscreen: true),
              )
            : Scaffold(
                appBar: AppBar(
                  title: Obx(
                    () => Text(
                      controller.channel.value.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  actions: [
                    Obx(
                      () => FavouriteStar(
                        isFavourite: controller.library.isFavourite(
                          controller.channel.value,
                        ),
                        onTap: () => controller.library.toggleFavourite(
                          controller.channel.value,
                        ),
                        size: 24,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(right: 16, left: 4),
                      child: Center(child: LiveBadge()),
                    ),
                  ],
                ),
                body: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: _PlayerStage(
                          controller: controller,
                          fullscreen: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ChannelInfo(controller: controller),
                    if (controller.matchTitle != null) ...[
                      const SizedBox(height: 14),
                      _MatchInfoCard(title: controller.matchTitle!),
                    ],
                    const SizedBox(height: 20),
                    _SwitchChannelRow(controller: controller),
                    const SizedBox(height: 20),
                    Container(
                      decoration: cardDecoration(),
                      padding: const EdgeInsets.all(16),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.amber,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'This is a public stream from the community '
                              'playlist. If it does not start, the link may '
                              'be down or geo-blocked right now — try '
                              'retry, or jump to the next channel.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      );
    });
  }
}

class _ChannelInfo extends StatelessWidget {
  const _ChannelInfo({required this.controller});

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final channel = controller.channel.value;
      final playing = controller.status.value == PlayerStatus.playing;
      final isFavourite = controller.library.isFavourite(channel);
      return Container(
        decoration: cardDecoration(radius: 18),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ChannelLogo(channel: channel, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        channel.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        controller.matchTitle ?? channel.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: controller.isInitialized.value
                        ? controller.togglePlay
                        : null,
                    icon: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 20,
                    ),
                    label: Text(playing ? 'Pause' : 'Play'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => controller.library.toggleFavourite(channel),
                  icon: Icon(
                    isFavourite
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 19,
                    color: AppColors.amber,
                  ),
                  label: Text(isFavourite ? 'Following' : 'Follow'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.cardBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

/// Which match this suggested channel was opened for.
class _MatchInfoCard extends StatelessWidget {
  const _MatchInfoCard({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            color: AppColors.accentDark,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Ye suggested channel hai — agar match yahan '
                  'na dikhe to dusra channel try karo.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.4,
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

/// Previous / next channel cards under the player.
class _SwitchChannelRow extends StatelessWidget {
  const _SwitchChannelRow({required this.controller});

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Rebuild when the current channel changes.
      controller.channel.value;
      final previous = controller.previousChannel;
      final next = controller.nextChannel;
      if (previous == null || next == null) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Switch channel'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SwitchCard(
                  label: 'Prev channel',
                  channelName: previous.name,
                  icon: Icons.skip_previous_rounded,
                  onTap: controller.playPrevious,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SwitchCard(
                  label: 'Next channel',
                  channelName: next.name,
                  icon: Icons.skip_next_rounded,
                  onTap: controller.playNext,
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}

class _SwitchCard extends StatelessWidget {
  const _SwitchCard({
    required this.label,
    required this.channelName,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String channelName;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: cardDecoration(radius: 16),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: AppColors.accent, size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                channelName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The video itself plus tap-to-show overlay controls that fade out
/// on their own while the stream plays.
class _PlayerStage extends StatelessWidget {
  const _PlayerStage({required this.controller, required this.fullscreen});

  final PlayerController controller;
  final bool fullscreen;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: controller.toggleControls,
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Obx(() => _videoLayer()),
            Obx(() {
              final visible = controller.controlsVisible.value;
              return AnimatedOpacity(
                opacity: visible ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: IgnorePointer(
                  ignoring: !visible,
                  child: _Controls(
                    controller: controller,
                    fullscreen: fullscreen,
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _videoLayer() {
    switch (controller.status.value) {
      case PlayerStatus.error:
        return _ErrorSurface(controller: controller);
      case PlayerStatus.loading:
        return const _BusySurface(label: 'Connecting to stream...');
      case PlayerStatus.playing:
      case PlayerStatus.paused:
      case PlayerStatus.buffering:
        final video = controller.video;
        if (video == null || !controller.isInitialized.value) {
          return const _BusySurface(label: 'Connecting to stream...');
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: video.value.size.width,
                height: video.value.size.height,
                child: VideoPlayer(video),
              ),
            ),
            if (controller.status.value == PlayerStatus.buffering)
              const _BusySurface(label: 'Buffering...'),
          ],
        );
    }
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller, required this.fullscreen});

  final PlayerController controller;
  final bool fullscreen;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black38,
      child: SafeArea(
        child: Column(
          children: [
            if (fullscreen)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: controller.toggleFullscreen,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                    ),
                    Expanded(
                      child: Obx(
                        () => Text(
                          controller.channel.value.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const LiveBadge(),
                  ],
                ),
              ),
            const Spacer(),
            Obx(() {
              final playing =
                  controller.status.value == PlayerStatus.playing ||
                  controller.status.value == PlayerStatus.buffering;
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (controller.canSwitch)
                    _RoundButton(
                      icon: Icons.skip_previous_rounded,
                      tooltip: 'Previous channel',
                      onTap: controller.playPrevious,
                    ),
                  const SizedBox(width: 18),
                  IconButton.filled(
                    onPressed: controller.isInitialized.value
                        ? controller.togglePlay
                        : null,
                    iconSize: 40,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.onAccent,
                      padding: const EdgeInsets.all(14),
                    ),
                    icon: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                  ),
                  const SizedBox(width: 18),
                  if (controller.canSwitch)
                    _RoundButton(
                      icon: Icons.skip_next_rounded,
                      tooltip: 'Next channel',
                      onTap: controller.playNext,
                    ),
                ],
              );
            }),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: Row(
                children: [
                  Obx(
                    () => IconButton(
                      onPressed: controller.toggleMute,
                      tooltip: controller.isMuted.value ? 'Unmute' : 'Mute',
                      icon: Icon(
                        controller.isMuted.value
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (controller.canSwitch)
                    IconButton(
                      onPressed: () => _showChannelList(controller),
                      tooltip: 'Channel list',
                      icon: const Icon(
                        Icons.playlist_play_rounded,
                        color: Colors.white,
                      ),
                    ),
                  const Spacer(),
                  IconButton(
                    onPressed: controller.toggleFullscreen,
                    tooltip: fullscreen ? 'Exit fullscreen' : 'Fullscreen',
                    icon: Icon(
                      fullscreen
                          ? Icons.fullscreen_exit_rounded
                          : Icons.fullscreen_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      iconSize: 30,
      style: IconButton.styleFrom(
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.all(10),
      ),
      icon: Icon(icon),
    );
  }
}

/// Bottom sheet with every channel from the list the player was
/// opened from — tap one to switch without leaving the player.
void _showChannelList(PlayerController controller) {
  controller.showControls();
  Get.bottomSheet<void>(
    Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.72),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.cardBorder,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: SectionHeader(
                title: 'Channels',
                trailing: '${controller.channels.length} in this list',
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 12),
                itemCount: controller.channels.length,
                itemBuilder: (context, index) {
                  final channel = controller.channels[index];
                  return Obx(() {
                    final current = channel.url == controller.channel.value.url;
                    return ListTile(
                      leading: ChannelLogo(channel: channel, size: 42),
                      title: Text(
                        channel.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: current
                              ? AppColors.accent
                              : AppColors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        channel.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      trailing: current
                          ? const Icon(
                              Icons.equalizer_rounded,
                              color: AppColors.accent,
                            )
                          : FavouriteStar(
                              isFavourite: controller.library.isFavourite(
                                channel,
                              ),
                              onTap: () =>
                                  controller.library.toggleFavourite(channel),
                            ),
                      onTap: () {
                        controller.switchTo(channel);
                        Get.back<void>();
                      },
                    );
                  });
                },
              ),
            ),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

class _BusySurface extends StatelessWidget {
  const _BusySurface({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.accent),
            const SizedBox(height: 14),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorSurface extends StatelessWidget {
  const _ErrorSurface({required this.controller});

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.tv_off_rounded, color: AppColors.live, size: 44),
              const SizedBox(height: 14),
              const Text(
                'Channel not working',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'This stream is not answering right now. '
                'Retry, or try another channel.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: controller.retry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Retry'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (controller.canSwitch)
                    OutlinedButton.icon(
                      onPressed: controller.playNext,
                      icon: const Icon(Icons.skip_next_rounded, size: 18),
                      label: const Text('Next channel'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
