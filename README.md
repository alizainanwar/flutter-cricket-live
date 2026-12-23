# Cricket Live

Live cricket channels and live scores in one app. Channels come from the
public iptv-org playlists, so the list refreshes itself every time the
app starts — cricket channels (PTV Sports, Willow, Ten Sports...) always
sit at the top.

## Features

- Watch Live tab with a searchable channel grid and category filters
- Fullscreen HLS player with auto-hide controls, next/previous channel
  and an in-player channel list
- Favourite channels (star) and a recently watched row, saved on device
- Cricket channels first, logos and categories from the playlist
- Pull to refresh, clean error state with retry when a stream is down
- Matches tab with live scores, fixtures and results, auto-refreshing
  every 45 seconds (powered by SportScore)
- Match detail with innings summary, runs-per-over chart and
  over-by-over scoring
- Team pages with fixtures and recent results — tap any team
  in a match card
- Competition points table and top scorers (where the API
  publishes them), from the table icon on a match card
- Favourite teams join favourite channels in the Favourites tab
- "Abhi live hai — kis channel par?" on the Watch and Matches
  tabs: every live match with suggested channel buttons (the
  public playlists have no programme guide, so they are channels
  to try, matched by competition and teams)
- "Aaj ke matches — kab start honge?": upcoming matches with
  local start times, a friendly countdown and a Remind me
  toggle, saved in the Favourites tab under "Mere reminders"
  (in-app reminders, no system notifications)

Note: the streams are third-party public links, so a channel can be
down or geo-blocked at any time. If one does not play, try another.

## Getting Started

```bash
flutter pub get
flutter run
```
