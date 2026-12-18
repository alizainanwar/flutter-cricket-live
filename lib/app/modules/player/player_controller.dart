import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../../config/stream_config.dart';
import '../../data/channel.dart';

enum PlayerStatus { loading, playing, paused, buffering, error }

class PlayerController extends GetxController {
  PlayerController(this.channel);

  final Channel channel;

  VideoPlayerController? video;
  final status = PlayerStatus.loading.obs;
  final isInitialized = false.obs;

  @override
  void onInit() {
    super.onInit();
    _start();
  }

  Future<void> _start() async {
    status.value = PlayerStatus.loading;
    isInitialized.value = false;
    final old = video;
    video = null;
    await old?.dispose();

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(channel.url),
      httpHeaders: channel.headers(StreamConfig.defaultUserAgent),
    );
    video = controller;
    controller.addListener(_onValueChanged);
    try {
      await controller.initialize();
      isInitialized.value = true;
      await controller.play();
      status.value = PlayerStatus.playing;
    } catch (_) {
      status.value = PlayerStatus.error;
    }
  }

  void _onValueChanged() {
    final value = video?.value;
    if (value == null) return;
    if (value.hasError) {
      status.value = PlayerStatus.error;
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
    } else {
      await controller.play();
      status.value = PlayerStatus.playing;
    }
  }

  /// Public streams come and go — retry rebuilds the player from
  /// scratch with the same channel.
  Future<void> retry() => _start();

  @override
  void onClose() {
    video?.removeListener(_onValueChanged);
    video?.dispose();
    super.onClose();
  }
}
