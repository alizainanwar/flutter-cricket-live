import 'dart:async';

import 'package:get/get.dart';

import '../../../config/scores_config.dart';
import '../../data/cricket_match.dart';
import '../../data/scores_service.dart';

class MatchDetailController extends GetxController {
  MatchDetailController(
    this.match, {
    ScoresService? service,
    this.autoLoad = true,
  }) : _service = service ?? ScoresService();

  /// The match as tapped in the list; shown straight away while the
  /// full scorecard loads.
  final CricketMatch match;
  final ScoresService _service;

  /// Tests turn this off and seed [detail] by hand.
  final bool autoLoad;

  final detail = Rxn<MatchDetail>();
  final isLoading = true.obs;
  final hasError = false.obs;

  /// Which innings tab is open.
  final selectedInnings = 0.obs;

  Timer? _timer;

  /// Freshest copy of the match we have.
  CricketMatch get currentMatch => detail.value?.match ?? match;

  List<Innings> get innings => detail.value?.innings ?? const [];

  Innings? get currentInnings {
    final all = innings;
    if (all.isEmpty) return null;
    final index = selectedInnings.value.clamp(0, all.length - 1);
    return all[index];
  }

  @override
  void onInit() {
    super.onInit();
    if (autoLoad) {
      load();
      // Keep the scorecard live while the match is running; the
      // timer stops itself once the match finishes.
      _timer = Timer.periodic(ScoresConfig.refreshInterval, (_) {
        if (currentMatch.isLive) {
          load(silent: true);
        } else {
          _timer?.cancel();
        }
      });
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }

  Future<void> load({bool silent = false}) async {
    final slug = match.slug;
    if (slug == null || slug.isEmpty) {
      // No slug from the API: show the summary we already have.
      detail.value = MatchDetail(match: match);
      isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = detail.value == null;
    hasError.value = false;
    try {
      detail.value = await _service.fetchMatchDetail(slug);
      if (selectedInnings.value >= innings.length) {
        selectedInnings.value = innings.isEmpty ? 0 : innings.length - 1;
      }
    } catch (_) {
      if (detail.value == null) hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void selectInnings(int index) => selectedInnings.value = index;
}
