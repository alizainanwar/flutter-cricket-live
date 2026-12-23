import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'cricket_match.dart';
import 'match_channels.dart';

/// One "remind me" for an upcoming match. Only what the
/// Favourites tab needs to render is kept.
class MatchReminder {
  const MatchReminder({
    required this.key,
    required this.home,
    required this.away,
    this.competition = '',
    this.time,
  });

  factory MatchReminder.fromMatch(CricketMatch match) => MatchReminder(
    key: matchKey(match),
    home: match.home,
    away: match.away,
    competition: match.competition,
    time: match.time,
  );

  factory MatchReminder.fromJson(Map<String, dynamic> json) => MatchReminder(
    key: json['key'] as String? ?? '',
    home: json['home'] as String? ?? '',
    away: json['away'] as String? ?? '',
    competition: json['competition'] as String? ?? '',
    time: DateTime.tryParse(json['time'] as String? ?? ''),
  );

  final String key;
  final String home;
  final String away;
  final String competition;
  final DateTime? time;

  String get title => '$home vs $away';

  Map<String, dynamic> toJson() => {
    'key': key,
    'home': home,
    'away': away,
    'competition': competition,
    'time': time?.toIso8601String(),
  };
}

/// Match reminders, kept on the device with GetStorage. These are
/// in-app reminders (the Favourites tab lists them with a live
/// countdown) — no system notifications are scheduled.
class ReminderLibrary extends GetxController {
  /// Tests pass an in-memory [memory] map instead of real storage.
  ReminderLibrary({Map<String, dynamic>? memory}) : _memory = memory;

  static const _key = 'match_reminders';

  final Map<String, dynamic>? _memory;
  GetStorage? _box;

  /// Soonest match first.
  final reminders = <MatchReminder>[].obs;

  @override
  void onInit() {
    super.onInit();
    final cutoff = DateTime.now().subtract(const Duration(hours: 6));
    reminders.value = _decode(
      _read(),
    ).where((r) => r.time == null || r.time!.isAfter(cutoff)).toList();
    _sort();
  }

  bool isSet(CricketMatch match) =>
      reminders.any((r) => r.key == matchKey(match));

  void toggle(CricketMatch match) {
    if (isSet(match)) {
      remove(matchKey(match));
    } else {
      reminders.add(MatchReminder.fromMatch(match));
      _sort();
      _write();
    }
  }

  void remove(String key) {
    reminders.removeWhere((r) => r.key == key);
    _write();
  }

  void _sort() {
    reminders.sort((a, b) {
      if (a.time == null) return 1;
      if (b.time == null) return -1;
      return a.time!.compareTo(b.time!);
    });
  }

  dynamic _read() {
    if (_memory != null) return _memory[_key];
    return (_box ??= GetStorage()).read<dynamic>(_key);
  }

  void _write() {
    final value = reminders.map((r) => r.toJson()).toList();
    if (_memory != null) {
      _memory[_key] = value;
    } else {
      (_box ??= GetStorage()).write(_key, value);
    }
  }

  List<MatchReminder> _decode(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((m) => MatchReminder.fromJson(Map<String, dynamic>.from(m)))
        .where((r) => r.key.isNotEmpty)
        .toList();
  }
}

/// The shared reminder library, registered once in main().
/// Views call this so a screen opened on its own still works.
ReminderLibrary findReminderLibrary() => Get.isRegistered<ReminderLibrary>()
    ? Get.find<ReminderLibrary>()
    : Get.put(ReminderLibrary(), permanent: true);
