import 'package:http/http.dart' as http;

import '../../config/stream_config.dart';
import 'channel.dart';

/// Fetches the public playlists and turns them into a clean,
/// cricket-first channel list.
class PlaylistService {
  PlaylistService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Downloads every configured playlist, merges them, removes
  /// duplicate stream URLs and puts cricket channels first.
  /// A playlist that fails to download is skipped; the call only
  /// throws when nothing could be loaded at all.
  Future<List<Channel>> loadChannels() async {
    final all = <Channel>[];
    Object? lastError;
    for (final url in StreamConfig.playlists) {
      try {
        final response = await _client
            .get(
              Uri.parse(url),
              headers: {'User-Agent': StreamConfig.defaultUserAgent},
            )
            .timeout(const Duration(seconds: 25));
        if (response.statusCode == 200) {
          all.addAll(parseM3u(response.body));
        } else {
          lastError = 'Playlist returned ${response.statusCode}';
        }
      } catch (e) {
        lastError = e;
      }
    }
    if (all.isEmpty) {
      throw Exception(lastError ?? 'No channels found');
    }
    return mergeAndSort(all);
  }

  /// Dedupe by stream URL, cricket channels first, then A–Z.
  static List<Channel> mergeAndSort(List<Channel> channels) {
    final seen = <String>{};
    final unique = <Channel>[];
    for (final channel in channels) {
      if (seen.add(channel.url)) unique.add(channel);
    }
    unique.sort((a, b) {
      final aCricket = isCricketChannel(a.name);
      final bCricket = isCricketChannel(b.name);
      if (aCricket != bCricket) return aCricket ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return unique;
  }

  static bool isCricketChannel(String name) {
    final lower = name.toLowerCase();
    return StreamConfig.cricketKeywords.any(lower.contains);
  }

  /// Parses M3U playlist text. Reads tvg-logo, group-title and the
  /// http-user-agent / http-referrer attributes (also the
  /// #EXTVLCOPT variants some playlists use).
  static List<Channel> parseM3u(String body) {
    final channels = <Channel>[];
    String? name;
    String? logo;
    String? group;
    String? userAgent;
    String? referrer;

    void reset() {
      name = null;
      logo = null;
      group = null;
      userAgent = null;
      referrer = null;
    }

    for (final rawLine in body.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#EXTINF')) {
        reset();
        logo = _attribute(line, 'tvg-logo');
        group = _attribute(line, 'group-title');
        userAgent = _attribute(line, 'http-user-agent');
        referrer = _attribute(line, 'http-referrer');
        final comma = line.lastIndexOf(',');
        name = comma >= 0 ? line.substring(comma + 1).trim() : 'Unknown';
      } else if (line.startsWith('#EXTVLCOPT:')) {
        final option = line.substring('#EXTVLCOPT:'.length);
        if (option.startsWith('http-user-agent=')) {
          userAgent = option.substring('http-user-agent='.length).trim();
        } else if (option.startsWith('http-referrer=')) {
          referrer = option.substring('http-referrer='.length).trim();
        }
      } else if (!line.startsWith('#')) {
        if (name != null && name!.isNotEmpty) {
          channels.add(
            Channel(
              name: name!,
              url: line,
              logo: (logo == null || logo!.isEmpty) ? null : logo,
              group: group,
              userAgent: userAgent,
              referrer: referrer,
            ),
          );
        }
        reset();
      }
    }
    return channels;
  }

  static String? _attribute(String line, String key) {
    final match = RegExp('$key="([^"]*)"').firstMatch(line);
    return match?.group(1);
  }
}
