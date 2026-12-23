import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../../config/stream_config.dart';
import '../../data/channel.dart';
import '../../data/channel_library.dart';

enum PlayerStatus { loading, playing, paused, buffering, error }

/// What the Watch / Favourites tabs hand to the player: the tapped
/// channel plus the list it came from, so next/previous and the
/// in-player channel list can move through that same list.
class PlayerArgs {
  const PlayerArgs({
    required this.channel,
    required this.channels,
    this.matchTitle,
  });

  final Channel channel;
  final List<Channel> channels;

  /// Set when the player was opened from a live/upcoming match's
  /// suggested channel, e.g. "Pakistan vs India · Asia Cup".
  final String? matchTitle;
}

class PlayerController extends GetxController {
  PlayerController(this.args, {ChannelLibrary? library, this.autoStart = true})
    : _library = library,
      channel = args.channel.obs;

  final PlayerArgs args;
  ChannelLibrary? _library;

  /// Tests turn this off to check channel switching without a stream.
  final bool autoStart;

  ChannelLibrary get library {
    if (_library != null) return _library!;
    _library = Get.isRegistered<ChannelLibrary>()
        ? Get.find<ChannelLibrary>()
        : Get.put(ChannelLibrary(), permanent: true);
    return _library!;
  }

  /// The channel on screen right now; changes on next/previous.
  final Rx<Channel> channel;
  List<Channel> get channels => args.channels;
  String? get matchTitle => args.matchTitle;

  /// The channels previous/next would switch to (wrapping around).
  Channel? get previousChannel => canSwitch
      ? channels[(currentIndex - 1 + channels.length) % channels.length]
      : null;
  Channel? get nextChannel =>
      canSwitch ? channels[(currentIndex + 1) % channels.length] : null;

  VideoPlayerController? video;
  final status = PlayerStatus.loading.obs;
  final isInitialized = false.obs;
  final isFullscreen = false.obs;
  final controlsVisible = true.obs;
  final isMuted = false.obs;

  Timer? _hideTimer;
  int _generation = 0;

  int get currentIndex =>
      channels.indexWhere((c) => c.url == channel.value.url);

  bool get canSwitch => channels.length > 1;

  @override
  void onInit() {
    super.onInit();
    library.recordWatched(channel.value);
    if (autoStart) _start();
  }

  Future<void> _start() async {
    final generation = ++_generation;
    status.value = PlayerStatus.loading;
    isInitialized.value = false;
    showControls();
    final old = video;
    video = null;
    old?.removeListener(_onValueChanged);
    await old?.dispose();
    if (generation != _generation) return;

    final current = channel.value;
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(current.url),
      httpHeaders: current.headers(StreamConfig.defaultUserAgent),
    );
    video = controller;
    controller.addListener(_onValueChanged);
    try {
      await controller.initialize();
      if (generation != _generation) return;
      await controller.setVolume(isMuted.value ? 0 : 1);
      isInitialized.value = true;
      await controller.play();
      status.value = PlayerStatus.playing;
      showControls();
    } catch (_) {
      if (generation == _generation) {
        status.value = PlayerStatus.error;
        controlsVisible.value = true;
      }
    }
  }

  void _onValueChanged() {
    final value = video?.value;
    if (value == null) return;
    if (value.hasError) {
      status.value = PlayerStatus.error;
      controlsVisible.value = true;
    } else if (value.isBuffering && status.value != PlayerStatus.paused) {
      status.value = PlayerStatus.buffering;
    } else if (value.isPlaying) {
      status.value = PlayerStatus.playing;
    }
  }

  Future<void> togglePlay() async {
    final controller = video;
    if (controller == null || !isInitialized.value) return;
    if (controller.value.isPlaying) {
      await controller.pause();
      status.value = PlayerStatus.paused;
      controlsVisible.value = true;
      _hideTimer?.cancel();
    } else {
      await controller.play();
      status.value = PlayerStatus.playing;
      showControls();
    }
  }

  Future<void> toggleMute() async {
    isMuted.value = !isMuted.value;
    await video?.setVolume(isMuted.value ? 0 : 1);
    showControls();
  }

  /// Switch to another channel from the same list. Wraps around at
  /// both ends so next/previous always goes somewhere.
  void switchTo(Channel next) {
    if (next.url == channel.value.url) return;
    channel.value = next;
    library.recordWatched(next);
    if (autoStart) _start();
  }

  void playNext() {
    if (!canSwitch) return;
    switchTo(channels[(currentIndex + 1) % channels.length]);
  }

  void playPrevious() {
    if (!canSwitch) return;
    switchTo(channels[(currentIndex - 1 + channels.length) % channels.length]);
  }

  /// Public streams come and go — retry rebuilds the player from
  /// scratch with the same channel.
  Future<void> retry() => _start();

  /// Show the overlay controls, then fade them out again while the
  /// stream is playing. Paused / error keeps them on screen.
  void showControls() {
    controlsVisible.value = true;
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 3500), () {
      if (status.value == PlayerStatus.playing ||
          status.value == PlayerStatus.buffering) {
        controlsVisible.value = false;
      }
    });
  }

  void toggleControls() {
    if (controlsVisible.value) {
      _hideTimer?.cancel();
      controlsVisible.value = false;
    } else {
      showControls();
    }
  }

  Future<void> toggleFullscreen() async {
    isFullscreen.value = !isFullscreen.value;
    if (isFullscreen.value) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await _restorePortrait();
    }
    showControls();
  }

  Future<void> _restorePortrait() async {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  @override
  void onClose() {
    _hideTimer?.cancel();
    _generation++;
    if (isFullscreen.value) _restorePortrait();
    video?.removeListener(_onValueChanged);
    video?.dispose();
    super.onClose();
  }
}
