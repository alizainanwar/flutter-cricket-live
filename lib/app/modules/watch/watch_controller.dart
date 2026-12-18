import 'package:get/get.dart';

import '../../data/channel.dart';
import '../../data/playlist_service.dart';

class WatchController extends GetxController {
  WatchController({PlaylistService? service, this.autoLoad = true})
    : _service = service ?? PlaylistService();

  final PlaylistService _service;

  /// Tests turn this off and seed [channels] by hand.
  final bool autoLoad;

  final channels = <Channel>[].obs;
  final isLoading = true.obs;
  final hasError = false.obs;
  final query = ''.obs;

  List<Channel> get cricketChannels =>
      channels.where((c) => PlaylistService.isCricketChannel(c.name)).toList();

  List<Channel> get visibleChannels {
    final q = query.value.trim().toLowerCase();
    if (q.isEmpty) return channels;
    return channels
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.subtitle.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    if (autoLoad) load();
  }

  Future<void> load() async {
    isLoading.value = channels.isEmpty;
    hasError.value = false;
    try {
      channels.value = await _service.loadChannels();
    } catch (_) {
      if (channels.isEmpty) hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void onSearchChanged(String value) => query.value = value;
}
