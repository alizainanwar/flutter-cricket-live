import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'competition.dart';

/// Favourite teams, kept on the device with GetStorage so they
/// survive app restarts. Whole teams are stored (name, slug,
/// logo) so the Favourites tab renders without any fetch.
class TeamLibrary extends GetxController {
  /// Tests pass an in-memory [memory] map instead of real storage.
  TeamLibrary({Map<String, dynamic>? memory}) : _memory = memory;

  static const _favouritesKey = 'favourite_teams';

  final Map<String, dynamic>? _memory;
  GetStorage? _box;

  final favourites = <TeamInfo>[].obs;

  @override
  void onInit() {
    super.onInit();
    favourites.value = _decode(_read(_favouritesKey));
  }

  bool isFavourite(TeamInfo team) =>
      team.slug != null && favourites.any((t) => t.slug == team.slug);

  void toggleFavourite(TeamInfo team) {
    if (team.slug == null || team.slug!.isEmpty) return;
    if (isFavourite(team)) {
      favourites.removeWhere((t) => t.slug == team.slug);
    } else {
      favourites.insert(0, team);
    }
    _write(_favouritesKey, favourites.map((t) => t.toJson()).toList());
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

  List<TeamInfo> _decode(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((m) => TeamInfo.fromJson(Map<String, dynamic>.from(m)))
        .where((t) => t.canOpen)
        .toList();
  }
}
