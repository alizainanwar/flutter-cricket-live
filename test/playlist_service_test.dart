import 'package:cricket_live/app/data/channel.dart';
import 'package:cricket_live/app/data/playlist_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseM3u', () {
    test('reads name, logo, group and header attributes', () {
      const body = '''
#EXTM3U
#EXTINF:-1 tvg-id="PTVSports.pk" tvg-logo="https://example.com/ptv.png" group-title="Sports" http-user-agent="MyAgent/1.0" http-referrer="https://example.com/",PTV Sports
https://example.com/ptv.m3u8
#EXTINF:-1 tvg-logo="" group-title="News",Some News
https://example.com/news.m3u8
''';
      final channels = PlaylistService.parseM3u(body);
      expect(channels, hasLength(2));
      expect(channels.first.name, 'PTV Sports');
      expect(channels.first.logo, 'https://example.com/ptv.png');
      expect(channels.first.group, 'Sports');
      expect(channels.first.userAgent, 'MyAgent/1.0');
      expect(channels.first.referrer, 'https://example.com/');
      expect(channels.last.logo, isNull);
    });

    test('reads EXTVLCOPT header lines', () {
      const body = '''
#EXTM3U
#EXTINF:-1 group-title="Sports",Willow Cricket
#EXTVLCOPT:http-user-agent=VlcAgent/2.0
#EXTVLCOPT:http-referrer=https://willow.example/
https://example.com/willow.m3u8
''';
      final channels = PlaylistService.parseM3u(body);
      expect(channels.single.userAgent, 'VlcAgent/2.0');
      expect(channels.single.referrer, 'https://willow.example/');
    });

    test('skips entries without a stream url', () {
      const body = '''
#EXTM3U
#EXTINF:-1,Broken Channel
#EXTINF:-1,Good Channel
https://example.com/good.m3u8
''';
      final channels = PlaylistService.parseM3u(body);
      expect(channels.map((c) => c.name), ['Good Channel']);
    });
  });

  group('mergeAndSort', () {
    test('dedupes by url and puts cricket channels first', () {
      final merged = PlaylistService.mergeAndSort(const [
        Channel(name: 'Zebra TV', url: 'https://x/z.m3u8'),
        Channel(name: 'Willow', url: 'https://x/w.m3u8'),
        Channel(name: 'Willow copy', url: 'https://x/w.m3u8'),
        Channel(name: 'Alpha TV', url: 'https://x/a.m3u8'),
        Channel(name: 'PTV Sports', url: 'https://x/p.m3u8'),
      ]);
      expect(merged.map((c) => c.name), [
        'PTV Sports',
        'Willow',
        'Alpha TV',
        'Zebra TV',
      ]);
    });
  });

  test('channel headers fall back to the default user-agent', () {
    const channel = Channel(name: 'A Sports', url: 'https://x/a.m3u8');
    expect(channel.headers('Fallback/1.0'), {'User-Agent': 'Fallback/1.0'});
  });
}
