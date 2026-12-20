import 'package:cricket_live/app/data/channel.dart';
import 'package:cricket_live/app/data/channel_library.dart';
import 'package:flutter_test/flutter_test.dart';

const _ptv = Channel(
  name: 'PTV Sports',
  url: 'https://example.com/ptv.m3u8',
  group: 'Sports',
);
const _willow = Channel(
  name: 'Willow Cricket',
  url: 'https://example.com/willow.m3u8',
  group: 'Sports',
);

void main() {
  test('toggleFavourite adds then removes, newest first', () {
    final library = ChannelLibrary(memory: {})..onInit();
    library.toggleFavourite(_ptv);
    library.toggleFavourite(_willow);
    expect(library.favourites.map((c) => c.name), [
      'Willow Cricket',
      'PTV Sports',
    ]);
    expect(library.isFavourite(_ptv), isTrue);

    library.toggleFavourite(_ptv);
    expect(library.favourites.map((c) => c.name), ['Willow Cricket']);
    expect(library.isFavourite(_ptv), isFalse);
  });

  test('favourites and recent survive a reload from storage', () {
    final memory = <String, dynamic>{};
    ChannelLibrary(memory: memory)
      ..onInit()
      ..toggleFavourite(_ptv)
      ..recordWatched(_willow);

    final reloaded = ChannelLibrary(memory: memory)..onInit();
    expect(reloaded.favourites.single.name, 'PTV Sports');
    expect(reloaded.favourites.single.group, 'Sports');
    expect(reloaded.recent.single.name, 'Willow Cricket');
  });

  test('recent is newest first, deduped and capped', () {
    final library = ChannelLibrary(memory: {})..onInit();
    for (var i = 0; i < 15; i++) {
      library.recordWatched(
        Channel(name: 'Channel $i', url: 'https://example.com/$i.m3u8'),
      );
    }
    expect(library.recent, hasLength(ChannelLibrary.maxRecent));
    expect(library.recent.first.name, 'Channel 14');

    // Re-watching an older channel moves it back to the front.
    library.recordWatched(library.recent.last);
    expect(library.recent.first.name, 'Channel 3');
    expect(library.recent.where((c) => c.name == 'Channel 3'), hasLength(1));
  });

  test('clearRecent empties the row and storage', () {
    final memory = <String, dynamic>{};
    final library = ChannelLibrary(memory: memory)
      ..onInit()
      ..recordWatched(_ptv)
      ..clearRecent();
    expect(library.recent, isEmpty);
    final reloaded = ChannelLibrary(memory: memory)..onInit();
    expect(reloaded.recent, isEmpty);
  });
}
