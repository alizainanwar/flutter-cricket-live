import 'dart:async';

import 'package:get/get.dart';

import '../../../config/scores_config.dart';
import '../../data/cricket_match.dart';
import '../../data/scores_service.dart';

class MatchesController extends GetxController {
  MatchesController({ScoresService? service, this.autoLoad = true})
    : _service = service ?? ScoresService();

  final ScoresService _service;

  /// Tests turn this off and seed [matches] by hand.
  final bool autoLoad;

  final matches = <CricketMatch>[].obs;
  final isLoading = true.obs;
  final hasError = false.obs;

  /// 'All', 'Live', 'Upcoming' or 'Results'.
  final selectedFilter = 'All'.obs;

  static const List<String> filters = ['All', 'Live', 'Upcoming', 'Results'];

  Timer? _timer;

  List<CricketMatch> get liveMatches => matches.where((m) => m.isLive).toList();

  /// Soonest first. The API keeps some stale "upcoming" entries
  /// whose start time is long past; those are dropped.
  List<CricketMatch> get upcomingMatches {
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    final list = matches
        .where(
          (m) => m.isUpcoming && (m.time == null || m.time!.isAfter(cutoff)),
        )
        .toList();
    list.sort((a, b) {
      if (a.time == null) return 1;
      if (b.time == null) return -1;
      return a.time!.compareTo(b.time!);
    });
    return list;
  }

  /// Most recent result first.
  List<CricketMatch> get finishedMatches {
    final list = matches.where((m) => m.isFinished).toList();
    list.sort((a, b) {
      if (a.time == null) return 1;
      if (b.time == null) return -1;
      return b.time!.compareTo(a.time!);
    });
    return list;
  }

  /// Matches for the current filter chip.
  List<CricketMatch> get visibleMatches {
    switch (selectedFilter.value) {
      case 'Live':
        return liveMatches;
      case 'Upcoming':
        return upcomingMatches;
      case 'Results':
        return finishedMatches;
      default:
        return [...liveMatches, ...upcomingMatches, ...finishedMatches];
    }
  }

  @override
  void onInit() {
    super.onInit();
    if (autoLoad) {
      load();
      // Live scores refresh on their own; the API edge-caches for
      // about a minute so this stays inside the free tier.
      _timer = Timer.periodic(
        ScoresConfig.refreshInterval,
        (_) => load(silent: true),
      );
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) isLoading.value = matches.isEmpty;
    hasError.value = false;
    try {
      matches.value = await _service.fetchMatches();
    } catch (_) {
      // Keep showing the last good list; only a first-load failure
      // becomes a full-screen error.
      if (matches.isEmpty) hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void selectFilter(String filter) => selectedFilter.value = filter;
}
