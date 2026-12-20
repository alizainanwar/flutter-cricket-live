import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'channel.dart';

/// Favourite channels and recently watched channels, kept on the
/// device with GetStorage so they survive app restarts.
///
/// Whole channels are stored (not just URLs) so favourites and the
/// recent row can render before the playlist has even loaded.
class ChannelLibrary extends GetxController {
  /// Tests pass an in-memory [memory] map instead of real storage.
  ChannelLibrary({Map<String, dynamic>? memory}) : _memory = memory;

  static const _favouritesKey = 'favourite_channels';
  static const _recentKey = 'recent_channels';
  static const maxRecent = 12;

  final Map<String, dynamic>? _memory;
  GetStorage? _box;

  final favourites = <Channel>[].obs;
  final recent = <Channel>[].obs;

  @override
  void onInit() {
    super.onInit();
    favourites.value = _decode(_read(_favouritesKey));
    recent.value = _decode(_read(_recentKey));
  }

  bool isFavourite(Channel channel) =>
      favourites.any((c) => c.url == channel.url);

  void toggleFavourite(Channel channel) {
    if (isFavourite(channel)) {
      favourites.removeWhere((c) => c.url == channel.url);
    } else {
      favourites.insert(0, channel);
    }
    _write(_favouritesKey, favourites.map((c) => c.toJson()).toList());
  }

  /// Newest first, no duplicates, capped at [maxRecent].
  void recordWatched(Channel channel) {
    recent
      ..removeWhere((c) => c.url == channel.url)
      ..insert(0, channel);
    if (recent.length > maxRecent) {
      recent.removeRange(maxRecent, recent.length);
    }
    _write(_recentKey, recent.map((c) => c.toJson()).toList());
  }

  void clearRecent() {
    recent.clear();
    _write(_recentKey, const []);
  }

  dynamic _read(String key) {
    if (_memory != null) return _memory[key];
    return (_box ??= GetStorage()).read<dynamic>(key);
  }

  void _write(String key, dynamic value) {
    if (_memory != null) {
      _memory[key] = value;
    } else {
      (_box ??= GetStorage()).write(key, value);
    }
  }

  List<Channel> _decode(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((m) => Channel.fromJson(Map<String, dynamic>.from(m)))
        .where((c) => c.url.isNotEmpty)
        .toList();
  }
}
