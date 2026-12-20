import 'package:get/get.dart';

import '../../data/channel.dart';
import '../../data/channel_library.dart';
import '../../data/playlist_service.dart';

class WatchController extends GetxController {
  WatchController({
    PlaylistService? service,
    this.autoLoad = true,
    ChannelLibrary? library,
  }) : _service = service ?? PlaylistService(),
       _library = library;

  final PlaylistService _service;
  ChannelLibrary? _library;

  /// Tests turn this off and seed [channels] by hand.
  final bool autoLoad;

  /// Favourites + recently watched, registered once in main().
  ChannelLibrary get library {
    if (_library != null) return _library!;
    _library = Get.isRegistered<ChannelLibrary>()
        ? Get.find<ChannelLibrary>()
        : Get.put(ChannelLibrary(), permanent: true);
    return _library!;
  }

  final channels = <Channel>[].obs;
  final isLoading = true.obs;
  final hasError = false.obs;
  final query = ''.obs;

  /// 'All', 'Cricket', or a playlist group-title like 'Sports'.
  final selectedCategory = 'All'.obs;

  List<Channel> get cricketChannels =>
      channels.where((c) => PlaylistService.isCricketChannel(c.name)).toList();

  /// Filter chips: All and Cricket first, then every group in the
  /// playlist (Sports, News, Entertainment...) A–Z.
  List<String> get categories {
    final groups =
        channels
            .map((c) => c.group?.trim() ?? '')
            .where((g) => g.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ['All', 'Cricket', ...groups];
  }

  List<Channel> get visibleChannels {
    var result = channels.toList();
    final category = selectedCategory.value;
    if (category == 'Cricket') {
      result = result
          .where((c) => PlaylistService.isCricketChannel(c.name))
          .toList();
    } else if (category != 'All') {
      result = result.where((c) => c.group?.trim() == category).toList();
    }
    final q = query.value.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result
          .where(
            (c) =>
                c.name.toLowerCase().contains(q) ||
                c.subtitle.toLowerCase().contains(q),
          )
          .toList();
    }
    return result;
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
      // A category that vanished from the fresh playlist falls back.
      if (!categories.contains(selectedCategory.value)) {
        selectedCategory.value = 'All';
      }
    } catch (_) {
      if (channels.isEmpty) hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void onSearchChanged(String value) => query.value = value;

  void selectCategory(String category) => selectedCategory.value = category;
}
