import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/channel.dart';
import '../data/cricket_match.dart';
import '../data/match_channels.dart';
import '../data/reminder_library.dart';
import '../modules/matches/matches_controller.dart';
import '../modules/player/player_controller.dart';
import '../modules/watch/watch_controller.dart';
import '../routes/app_pages.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';
import 'match_widgets.dart';

/// The shared Watch controller, or null on a screen opened without
/// the home tabs (some widget tests). Finding it also starts the
/// playlist load, so channel buttons fill in on their own.
WatchController? findWatchController() =>
    Get.isRegistered<WatchController>() ? Get.find<WatchController>() : null;

/// The shared Matches controller, or null when not registered.
MatchesController? findMatchesController() =>
    Get.isRegistered<MatchesController>()
    ? Get.find<MatchesController>()
    : null;

/// Open the player on a suggested channel for [match], with the
/// match name shown in the player.
void openMatchChannel(
  Channel channel,
  List<Channel> channels,
  CricketMatch match,
) {
  Get.toNamed<void>(
    AppRoutes.player,
    arguments: PlayerArgs(
      channel: channel,
      channels: channels,
      matchTitle: matchTitle(match),
    ),
  );
}

/// Suggested channel buttons for a match. Honest labelling: the
/// public playlists have no programme guide, so these are
/// channels to try, not a promise the match is on them.
class SuggestedChannelsRow extends StatelessWidget {
  const SuggestedChannelsRow({
    super.key,
    required this.match,
    required this.channels,
    this.channelsLoading = false,
    this.label = 'Dekhne ke liye ye channels try karo:',
  });

  final CricketMatch match;
  final List<Channel> channels;
  final bool channelsLoading;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final suggested = suggestedChannels(match, channels);
    if (suggested.isEmpty) {
      return Text(
        channelsLoading
            ? 'Channels load ho rahe hain…'
            : 'Playlist mein cricket channel nahi mila — '
                  'Watch Live tab se koi channel try karo.',
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final channel in suggested)
              _ChannelButton(
                channel: channel,
                onTap: () => openMatchChannel(channel, channels, match),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChannelButton extends StatelessWidget {
  const _ChannelButton({required this.channel, required this.onTap});

  final Channel channel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.play_arrow_rounded,
                color: AppColors.onAccent,
                size: 16,
              ),
              const SizedBox(width: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 170),
                child: Text(
                  channel.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.onAccent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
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

/// Channel buttons wired to the shared playlist. Used as a match
/// card footer and on the match detail screen.
class MatchChannelsFooter extends StatelessWidget {
  const MatchChannelsFooter({super.key, required this.match, this.label});

  final CricketMatch match;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final watch = findWatchController();
    if (watch == null) {
      return SuggestedChannelsRow(
        match: match,
        channels: const [],
        label: label ?? 'Dekhne ke liye ye channels try karo:',
      );
    }
    return Obx(
      () => SuggestedChannelsRow(
        match: match,
        channels: watch.channels.toList(),
        channelsLoading: watch.isLoading.value,
        label: label ?? 'Dekhne ke liye ye channels try karo:',
      ),
    );
  }
}

/// "Remind me" toggle for an upcoming match, saved on device.
class RemindButton extends StatelessWidget {
  const RemindButton({super.key, required this.match});

  final CricketMatch match;

  @override
  Widget build(BuildContext context) {
    final library = findReminderLibrary();
    return Obx(() {
      final isSet = library.isSet(match);
      return Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('remind-${matchKey(match)}'),
          onTap: () => library.toggle(match),
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isSet ? AppColors.accentSoft : AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isSet ? AppColors.accent : AppColors.cardBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSet
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: isSet ? AppColors.accentDark : AppColors.textSecondary,
                  size: 16,
                ),
                const SizedBox(width: 5),
                Text(
                  isSet ? 'Reminder set' : 'Remind me',
                  style: TextStyle(
                    color: isSet
                        ? AppColors.accentDark
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Upcoming match footer: local start time, friendly countdown,
/// remind-me toggle and the channels likely to carry it.
class UpcomingMatchFooter extends StatelessWidget {
  const UpcomingMatchFooter({super.key, required this.match});

  final CricketMatch match;

  @override
  Widget build(BuildContext context) {
    final time = match.time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.schedule_rounded,
              color: AppColors.royal,
              size: 17,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                time == null
                    ? formatStartCountdown(time)
                    : '${formatStartCountdown(time)} · '
                          '${formatClock12h(time)}',
                maxLines: 2,
                style: const TextStyle(
                  color: AppColors.royalDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            RemindButton(match: match),
          ],
        ),
        const SizedBox(height: 11),
        MatchChannelsFooter(
          match: match,
          label: 'Likely channels — ye try karna:',
        ),
      ],
    );
  }
}

/// WON / LOST / DRAW pill for a team's finished match.
class ResultPill extends StatelessWidget {
  const ResultPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (label) {
      'WON' => (AppColors.accentSoft, AppColors.accentDark),
      'LOST' => (AppColors.liveSoft, AppColors.live),
      _ => (AppColors.surfaceLight, AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// "Abhi live hai — kis channel par?" for the Watch tab: every
/// live match with suggested channel buttons. Hidden when no
/// match is live.
class WatchLiveMatchesSection extends StatelessWidget {
  const WatchLiveMatchesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final matches = findMatchesController();
    if (matches == null) return const SizedBox.shrink();
    return Obx(() {
      final live = matches.liveMatches;
      if (live.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Abhi live hai — kis channel par?',
              trailing: '${live.length} live',
              color: AppColors.live,
            ),
            const SizedBox(height: 6),
            const Text(
              'Suggested channels hain — public playlist mein '
              'programme guide nahi hota, is liye jo channel '
              'match dikha raha ho wahi chalega.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            for (final match in live)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MatchCard(
                  match: match,
                  footer: MatchChannelsFooter(match: match),
                  onTap: () => Get.toNamed<void>(
                    AppRoutes.matchDetail,
                    arguments: match,
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}

/// "Aaj ke matches — kab start honge?" for the Watch tab: the
/// next few upcoming matches with start times and reminders.
class WatchUpcomingMatchesSection extends StatelessWidget {
  const WatchUpcomingMatchesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final matches = findMatchesController();
    if (matches == null) return const SizedBox.shrink();
    return Obx(() {
      final upcoming = matches.upcomingMatches.take(3).toList();
      if (upcoming.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Aaj ke matches — kab start honge?',
              trailing: '${upcoming.length} upcoming',
              color: AppColors.royal,
            ),
            const SizedBox(height: 12),
            for (final match in upcoming)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MatchCard(
                  match: match,
                  footer: UpcomingMatchFooter(match: match),
                  onTap: () => Get.toNamed<void>(
                    AppRoutes.matchDetail,
                    arguments: match,
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}
