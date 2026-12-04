# Sidescreen

An always-on information dashboard for the Mac mini's portable display (1920×1080).

**Ambient mode**
- Clock, date, and a **weather card** with a 7-day forecast that takes turns with your Apple Reminders and agenda, a **Spotify** pill (cover, track, artist, progress, previous / play-pause / next) that appears while the Spotify app plays and folds away 2 minutes after you pause, and a small **YouTube** button that expands into a link box (or just paste a YouTube link anywhere on the dashboard).
- **Info card** (rotates): TL rates and gram gold with 30-day trend lines, crypto (and stocks, with a key), World news, Türkiye news, and **AI**: AI news (Hugging Face, OpenAI, DeepMind, MIT Tech Review, The Verge, TechCrunch, Simon Willison), models trending on Hugging Face (likes, downloads, task), and Hugging Face's papers of the day (upvotes, organisation, first sentence of the abstract). Joke and uncensored fine-tunes are left out of the trending list.
- **Sports card** (rotates, with Football / Basketball / Tennis tabs): your teams, today's football with live scores, league tables (Süper Lig, Premier League, La Liga, Bundesliga, Serie A, Ligue 1, Champions League, Europa League, Conference League), EuroLeague and EuroCup games and standings (clubs you follow in football are highlighted in basketball too), ATP/WTA matches and rankings. Competition logos, and a red LIVE badge when something is being played.
- **Follow teams and tennis players** with the star button on the sports card (ATP / WTA players tabs for tennis). Followed teams are highlighted in tables and matches, shown first, and get a "Your teams" panel with their position and next fixture. Followed players are highlighted in matches and rankings, and once you follow any, tennis alerts are for them only.
- **Alerts** at the top of the screen (also over a video). Click one to dismiss it. At most 4 show at once; goals stay longest.
  - Football: a reminder before your teams play, kick-off, every goal with the scorer (own goals credited to the right team; if ESPN hasn't named the scorer yet, the alert fills it in when it does), goals ruled out by VAR, half time and full time.
  - Basketball (EuroLeague / EuroCup): tip-off, the end of each quarter and half time with who's leading, and the final score.
  - Tennis: match start, each set, and the winner, for matches with a top-10 player or from the quarter-finals on.
  - Reminders when they're due, and Claude sessions that need you.
- Claude Code sessions: needs you, working, done. "Needs you" covers permission prompts, Claude's question dialogs and plan approvals, and replies that end by asking you something. The card grows and shrinks with the number of sessions, and the sports card uses the space it frees. Session states are kept in `sessions.json`, so they survive a server restart. The card takes turns between your sessions and **today's usage**: tokens (including cache), output, active time and number of sessions, plus an hour-by-hour chart and the busiest projects when there's room. It never leaves the sessions while one needs you, and keeps one height for both views; click it to switch. Usage is read from Claude Code's own transcripts in `~/.claude/projects`; nothing leaves the Mac.
- **Night clock** (moon button next to YouTube): a large, dim clock with the date, temperature, your next event or match, live scores of your teams and Claude sessions that need you. Tap to wake. Set it to come on by itself during the night hours in Settings.
- **Settings** (gear button): weather location (city search), rotation speed, alerts, night hours, brightness and night clock, and which leagues, competitions, tours, rates and crypto to show. Saved to `prefs.json` on top of `config.json`; the stock key, calendar links, port and display stay in `config.json` only.
- **Pick a view** on the info and sports cards. The info card has Markets / News / AI tabs (chips: Rates, Crypto; World, Türkiye; News, Trending models, Papers); the sports card has Football / Basketball / Tennis tabs, and a row of chips lists every view of that sport (Your teams, Today, each league table, EuroLeague / EuroCup games and tables, ATP / WTA matches and rankings). Tap one to keep it on screen; it gets a blue dot and stops rotating, even after a reload. Tap it again (or a sport tab, or the card) to resume rotating. A red dot on a chip means something in it is live.
- Click a rotating card to skip to its next panel. The page reloads itself when the server or page is updated.

**Match mode**: paste a YouTube link and the video takes ~75% of the screen, with a slim rail on the right: clock, weather, rates, live scores (your teams' games today first, then every live match, as many as fit), Claude sessions, and Next (the sooner of your next calendar event and your teams' next match). Goal and kick-off alerts, reminders, and an amber alert when a Claude session needs you appear over the video. Esc exits.

Dims at night and drifts a few pixels every 2 minutes to avoid burn-in.

## Install

Needs macOS, Python 3.9+ (the one that comes with the Xcode command line tools is fine) and Google Chrome. Claude Code is optional: without it the sessions card just stays empty.

```bash
git clone https://github.com/EngincanVaran/sidescreen.git
cd sidescreen
./install.sh
```

This will:
1. Create `config.json` from `config.example.json` if it doesn't exist yet. Your `config.json`, `prefs.json` (followed teams) and `sessions.json` stay out of git.
2. Add two LaunchAgents: `com.sidescreen.server` (the server, restarted if it crashes) and `com.sidescreen.display` (opens Chrome fullscreen on the portable screen at login).
3. Add HTTP hooks to `~/.claude/settings.json`, after backing it up to `settings.json.bak-sidescreen-<time>`. Your other settings and hooks stay as they are. Re-running doesn't add duplicates.

Options: `--with-calendar` also installs the calendar libraries, and `--no-hooks` leaves `settings.json` alone.

Remove everything with `./uninstall.sh` (add `--purge` to also delete the dashboard's Chrome profile at `~/.sidescreen-chrome`).

Logs are in `~/Library/Logs/sidescreen-server.log` and `sidescreen-display.log`.

## Try it without installing

```bash
python3 server.py
```

(Copy `config.example.json` to `config.json` first if you want to change settings.) Then open http://127.0.0.1:8765. Add `?demo` to the address to see sample sessions, agenda, rates, news and sports.

Send a fake hook event:

```bash
curl -X POST http://127.0.0.1:8765/api/hook -d '{"hook_event_name":"PermissionRequest","session_id":"t1","cwd":"/tmp/demo","tool_name":"Bash","tool_input":{"command":"ls"}}'
```

## On your Wi-Fi: the dashboard, and sessions from your other Macs

`python3 scripts/remote.py enable` (below) also lets any device on your network open the dashboard: it prints a link like `http://Your-Mac.local:8766/?key=…`. Open it once; the browser keeps the key in a cookie and drops it from the address bar. Without the key, every request gets 401. Anyone with the key can see the dashboard (Claude prompts, calendar, reminders), so keep it private; `python3 scripts/remote.py rotate` makes a new one.

### Sessions from your other Macs

Claude Code sessions on another Mac (a MacBook, say) can show up here too, tagged with that Mac's name.

1. On this Mac (the one with the screen):

   ```bash
   python3 scripts/remote.py enable
   ```

   It makes a secret token, opens a small listener on port 8766 that accepts only Claude Code hook events carrying that token, restarts the server and prints the command for the other Mac. The dashboard itself stays reachable from this Mac only. `python3 scripts/remote.py show` prints the command again; `disable` turns the listener off.

2. On the other Mac, run the printed command. It adds hooks to that Mac's `~/.claude/settings.json` (backed up first) that send events to this Mac with the token. A second command it prints checks the connection (`204` means it works). Start a new session there (running ones keep their old hooks).

   Claude Code won't send HTTP hooks to home-network addresses, so these are command hooks: a background `curl` that posts each event. They never make the other Mac wait.

Both Macs need to reach each other: the same home network works out of the box (`Your-Mac.local`). From elsewhere, use something like Tailscale and its address instead. When this Mac can't be reached, the background curl just fails quietly. Events travel unencrypted over the local network (prompts included); over Tailscale they're encrypted.

Usage numbers (tokens, active time) still count only this Mac's sessions.

## Calendar

The agenda reads the Mac's own calendars directly: everything Calendar.app shows (iCloud, Google, Exchange accounts added in System Settings), with repeating events, and events that span several days on each day they cover.

macOS only lets apps (not scripts) ask for calendar access, so `install.sh` builds a tiny helper app, `build/Sidescreen Calendar.app`, from `scripts/calendar-helper/` (needs the Xcode command line tools: `xcode-select --install`). The server runs it every 5 minutes. The first time, macOS asks whether "Sidescreen Calendar" may access your calendars; click Allow. If you said no, allow it in System Settings → Privacy & Security → Calendars. Rebuilding the helper may ask again. Limit it to some calendars with `apple_calendar.calendars`, or turn it off with `"apple_calendar": {"enabled": false}`.

You can also add iCal links (a calendar's address in the standard `.ics` format), for calendars that aren't on this Mac:

- **Apple Calendar (iCloud)**: in Calendar, right-click the calendar → Share Calendar → tick **Public Calendar** and copy the `webcal://` link. Anyone who has that link can read the calendar, so keep it private.
- **Google Calendar**: Settings → your calendar → "Secret address in iCal format".

Put the links in `calendars` in `config.json` and run `./install.sh --with-calendar`. The links are never sent to the page.

## Apple Reminders

Open reminders due in the next 30 days (and overdue ones) show in the weather card's rotation, and an alert pops up when one is due (all-day ones at 09:00). They're read every 3 minutes by a second tiny helper app, `build/Sidescreen Reminders.app` (built from `scripts/calendar-helper/` like the calendar one), straight from the Mac's reminders store, so the Reminders app never opens. The first time, macOS asks whether "Sidescreen Reminders" may access your reminders; if you said no, allow it in System Settings → Privacy & Security → Reminders. EventKit has no "flagged", so high-priority reminders are shown as flagged.

## Spotify

The server reads the Spotify desktop app directly (every 2 seconds while it's open), so there's no Spotify login or API key. It never opens Spotify itself. The first time, macOS asks whether "python3" may control Spotify; if you said no, allow it in System Settings → Privacy & Security → Automation. To turn it off, set `"spotify": {"enabled": false}` in `config.json`.

## Stocks

Stocks need a free key from [Twelve Data](https://twelvedata.com) (about 800 requests a day). Put it in `stocks.api_key` and the symbols you want in `stocks.symbols`. The server spaces out requests to stay inside the free limit. Check the free plan covers the exchange you want (e.g. Borsa Istanbul) before relying on it.

## Config (`config.json`)

| Key | What it does |
|---|---|
| `port` | Server port (default 8765). Re-run `install.sh` after changing it. |
| `display` | Part of the screen name to open on, e.g. `"ASUS"`. Empty = the smallest non-main screen. Re-run `install.sh` after changing it. |
| `location`, `timezone`, `locale`, `hour12` | Weather location and clock format. |
| `apple_calendar` | `enabled` (default `true`) and `calendars` (names; empty = all). |
| `calendars`, `calendar_days_ahead` | Extra iCal links (see above) and how many days to load. |
| `night_dim` | When to dim the screen, and how bright it stays (`opacity`). |
| `rotate_seconds` | How long each panel stays up. The two cards take turns. |
| `markets` | Truncgil codes: `USD`, `EUR`, `GBP`, `GRA` (gram gold), `CEYREKALTIN` (quarter gold), … |
| `crypto` | CoinGecko ids: `bitcoin`, `ethereum`, `solana`, … |
| `stocks` | `api_key` (Twelve Data) and `symbols`. Hidden until a key is set. |
| `reminders` | `enabled`, `lists` (empty = all lists), `days_ahead`. |
| `spotify` | `enabled` (default `true`). |
| `remote` | `enabled`, `port` (8766), `token`: sessions from other Macs. Set up with `scripts/remote.py`. |
| `kickoff_reminder_minutes` | Alert this many minutes before a followed team plays (0 = off). |
| `night_clock` | `"off"` (only with the moon button) or `"auto"` (also during `night_dim` hours). |
| `goal_alerts` | `"followed"` (your teams only; in basketball, clubs with the same name as a team you follow) or `"all"` (every live game, including all tennis matches). |
| `news` | Groups of RSS feeds, each with a `name` and `feeds`. Optional `exclude` hides headlines containing any of those words. |
| `football` | ESPN codes: `tur.1`, `eng.1`, `esp.1`, `ger.1`, `ita.1`, `fra.1`, `uefa.champions`, `uefa.europa`, `uefa.europa.conf`. |
| `tennis` | `atp`, `wta`. |
| `basketball` | `E` (EuroLeague), `U` (EuroCup). |

Restart the server after editing config: `launchctl kickstart -k gui/$(id -u)/com.sidescreen.server`.

Other Turkish feeds that work: `https://www.hurriyet.com.tr/rss/gundem`, `https://www.aa.com.tr/tr/rss/default?cat=guncel`, `https://www.trthaber.com/manset_articles.rss`.

## How it works

- `server.py`: Python 3.9+ standard library only, listening on `127.0.0.1` only.
  - `POST /api/hook`: Claude Code hook events. Always answers `204` so it never blocks a session.
  - `GET /api/status`: sessions, sorted waiting → error → working → done → idle. Sessions idle for 8 h are dropped.
  - `GET /api/markets`, `/api/news`, `/api/football`, `/api/basketball`, `/api/tennis`, `/api/calendar`: cached on the server (rates 1 min, crypto 2 min, 30-day trends 3–6 h, news 10 min, scores 30 s while live / 5 min otherwise (basketball 45 s / 5 min), Apple Calendar 5 min, tables 10 min, fixtures 1 h, rankings 6 h, calendar 5 min). If a source is down, the last good data is kept.
  - `GET /api/spotify`, `POST /api/spotify` (`{"cmd": "playpause" | "next" | "previous"}`, same rules as prefs): what Spotify is playing, and its controls.
  - `GET /api/myteams`, `/api/reminders`: followed teams' positions and next fixtures; Apple Reminders (read in the background every 3 minutes).
  - `GET /api/usage`: today's Claude Code token use.
  - `GET /api/ai`: trending Hugging Face models (every 30 min) and papers of the day (hourly).
  - `GET /api/settings`: what the settings panel can change, and the current values.
  - `GET`/`POST /api/prefs`: followed teams and players, and settings, saved to `prefs.json`. Writes are only accepted as JSON from the dashboard's own address.
  - `GET /api/config`: public settings only.
- `static/index.html`: the whole dashboard. Weather comes straight from Open-Meteo.
- `scripts/hooks.py`: adds/removes the hooks in `settings.json` (with `--token` and `--machine` for sending to another Mac).
- `scripts/remote.py`: turns on the token-protected listener for other Macs' sessions.
- `scripts/open-display.sh` + `scripts/screen-frame.js`: find the portable screen and open Chrome on it.
- `scripts/spotify.js`: reads Spotify
- `scripts/calendar-helper/`: the Sidescreen Calendar and Sidescreen Reminders helper apps (Swift, EventKit) (JavaScript for Automation, run with `osascript`).

Data sources (no API keys): [Open-Meteo](https://open-meteo.com) for weather, [Truncgil Finans](https://finans.truncgil.com) for TL rates and gold, [Frankfurter](https://frankfurter.dev) (ECB) for 30-day currency trends, [CoinGecko](https://www.coingecko.com) for crypto and the gold trend (PAX Gold, one token per troy ounce, as a stand-in), ESPN's public site API for football, tennis and logos, the official EuroLeague API for basketball, the Hugging Face API for trending models and daily papers, and publishers' RSS feeds for news. Stocks use Twelve Data with your key. Truncgil and ESPN are unofficial and could change without notice.
