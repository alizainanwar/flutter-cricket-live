import 'package:get/get.dart';

import '../../data/competition.dart';
import '../../data/scores_service.dart';

class CompetitionController extends GetxController {
  CompetitionController(
    this.args, {
    ScoresService? service,
    this.autoLoad = true,
  }) : _service = service ?? ScoresService();

  final CompetitionArgs args;
  final ScoresService _service;

  /// Tests turn this off and seed the lists by hand.
  final bool autoLoad;

  final standings = <StandingRow>[].obs;
  final topScorers = <TopScorer>[].obs;
  final isLoading = true.obs;
  final hasError = false.obs;

  /// 0 = points table, 1 = top scorers.
  final selectedTab = 0.obs;

  @override
  void onInit() {
    super.onInit();
    if (autoLoad) load();
  }

  Future<void> load() async {
    isLoading.value = standings.isEmpty && topScorers.isEmpty;
    hasError.value = false;
    try {
      // Both together; a 404 from either comes back as an empty
      // list from the service, not an error.
      final results = await Future.wait([
        _service.fetchStandings(args.slug),
        _service.fetchTopScorers(args.slug),
      ]);
      standings.value = results[0] as List<StandingRow>;
      topScorers.value = results[1] as List<TopScorer>;
    } catch (_) {
      if (standings.isEmpty && topScorers.isEmpty) hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void selectTab(int tab) => selectedTab.value = tab;
}
