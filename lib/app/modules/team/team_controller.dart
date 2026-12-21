import 'package:get/get.dart';

import '../../data/competition.dart';
import '../../data/scores_service.dart';

class TeamController extends GetxController {
  TeamController(this.args, {ScoresService? service, this.autoLoad = true})
    : _service = service ?? ScoresService();

  final TeamArgs args;
  final ScoresService _service;

  /// Tests turn this off and seed [data] by hand.
  final bool autoLoad;

  final data = Rxn<TeamPageData>();
  final isLoading = true.obs;
  final hasError = false.obs;

  /// The team to show in the header: fetched data wins, the
  /// navigation arguments cover the loading state.
  TeamInfo get team => data.value?.team ?? args.team;

  @override
  void onInit() {
    super.onInit();
    if (autoLoad) load();
  }

  Future<void> load() async {
    isLoading.value = data.value == null;
    hasError.value = false;
    try {
      data.value = await _service.fetchTeam(
        args.team.slug ?? '',
        fallback: args.team,
      );
    } catch (_) {
      if (data.value == null) hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }
}
