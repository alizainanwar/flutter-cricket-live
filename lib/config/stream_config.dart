/// All stream sources live here so they can be swapped in one place.
///
/// The channels come from the public iptv-org playlists, fetched and
/// parsed at runtime so the list stays fresh as the community updates
/// the links. These are third-party public streams: some may be dead
/// or geo-blocked at any time, so the player always offers a retry.
class StreamConfig {
  StreamConfig._();

  /// Sports channels worldwide (Willow, ESPN family, Sky Sports...).
  static const String sportsPlaylist =
      'https://iptv-org.github.io/iptv/categories/sports.m3u';

  /// Pakistan channels (PTV Sports, Ten Sports Pakistan, Geo Super...).
  static const String pakistanPlaylist =
      'https://iptv-org.github.io/iptv/countries/pk.m3u';

  static const List<String> playlists = [sportsPlaylist, pakistanPlaylist];

  /// Channels whose name contains one of these are shown first.
  static const List<String> cricketKeywords = [
    'cricket',
    'willow',
    'ptv sports',
    'ten sports',
    'geo super',
    'a sports',
    'star sports',
    'sky sports',
    'sky sport',
    'fox cricket',
    'supersport',
    'sony sports',
    'dd sports',
    't sports',
    'flow sports',
    'sirasa',
  ];

  /// Sent when a playlist entry does not carry its own user-agent.
  static const String defaultUserAgent =
      'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36';
}
