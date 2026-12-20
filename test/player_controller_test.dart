import 'package:cricket_live/app/data/channel.dart';
import 'package:cricket_live/app/data/channel_library.dart';
import 'package:cricket_live/app/modules/player/player_controller.dart';
import 'package:flutter_test/flutter_test.dart';

const _channels = [
  Channel(name: 'PTV Sports', url: 'https://example.com/ptv.m3u8'),
  Channel(name: 'Willow Cricket', url: 'https://example.com/willow.m3u8'),
  Channel(name: 'Geo Super', url: 'https://example.com/geo.m3u8'),
];

PlayerController makePlayer(ChannelLibrary library, {int start = 0}) {
  return PlayerController(
    PlayerArgs(channel: _channels[start], channels: _channels),
    library: library,
    autoStart: false,
  )..onInit();
}

void main() {
  test('next and previous move through the list and wrap around', () {
    final library = ChannelLibrary(memory: {})..onInit();
    final player = makePlayer(library);

    player.playNext();
    expect(player.channel.value.name, 'Willow Cricket');
    player.playNext();
    expect(player.channel.value.name, 'Geo Super');
    player.playNext();
    expect(player.channel.value.name, 'PTV Sports');

    player.playPrevious();
    expect(player.channel.value.name, 'Geo Super');
    player.onClose();
  });

  test('switching records recently watched, newest first', () {
    final library = ChannelLibrary(memory: {})..onInit();
    final player = makePlayer(library);
    expect(library.recent.map((c) => c.name), ['PTV Sports']);

    player.playNext();
    expect(library.recent.map((c) => c.name), ['Willow Cricket', 'PTV Sports']);
    player.onClose();
  });

  test('switchTo the same channel is a no-op', () {
    final library = ChannelLibrary(memory: {})..onInit();
    final player = makePlayer(library);
    player.switchTo(_channels.first);
    expect(player.channel.value.name, 'PTV Sports');
    expect(library.recent, hasLength(1));
    player.onClose();
  });

  test('a single-channel list cannot switch', () {
    final library = ChannelLibrary(memory: {})..onInit();
    final player = PlayerController(
      PlayerArgs(channel: _channels.first, channels: [_channels.first]),
      library: library,
      autoStart: false,
    )..onInit();
    expect(player.canSwitch, isFalse);
    player.playNext();
    expect(player.channel.value.name, 'PTV Sports');
    player.onClose();
  });
}
