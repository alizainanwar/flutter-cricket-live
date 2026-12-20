/// One live channel parsed from a public IPTV playlist.
class Channel {
  const Channel({
    required this.name,
    required this.url,
    this.logo,
    this.group,
    this.userAgent,
    this.referrer,
  });

  factory Channel.fromJson(Map<String, dynamic> json) {
    return Channel(
      name: json['name'] as String? ?? 'Unknown',
      url: json['url'] as String? ?? '',
      logo: json['logo'] as String?,
      group: json['group'] as String?,
      userAgent: json['userAgent'] as String?,
      referrer: json['referrer'] as String?,
    );
  }

  final String name;
  final String url;
  final String? logo;
  final String? group;
  final String? userAgent;
  final String? referrer;

  Map<String, dynamic> toJson() => {
    'name': name,
    'url': url,
    'logo': logo,
    'group': group,
    'userAgent': userAgent,
    'referrer': referrer,
  };

  /// Headers the player should send for this stream. Some public
  /// streams only answer when their user-agent / referrer is present.
  Map<String, String> headers(String fallbackUserAgent) {
    return {
      'User-Agent': userAgent ?? fallbackUserAgent,
      if (referrer != null && referrer!.isNotEmpty) 'Referer': referrer!,
    };
  }

  /// Short label shown under the channel name.
  String get subtitle {
    final g = group?.trim();
    if (g != null && g.isNotEmpty) return g;
    return 'Live stream';
  }

  @override
  bool operator ==(Object other) => other is Channel && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
