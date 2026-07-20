# Startline AI — build log & next-stage plan

Status as of **2026-07-20**. This is the handoff note for picking the project
back up: what's done, what's known-imperfect, and what to build next.

---

## Where the project stands

Three repos, all public under `hungnv26`, all working:

| Repo | State |
|---|---|
| [startline-vault](https://github.com/hungnv26/startline-vault) | PDF ingest + offline FTS5 search. Pilot corpus (F1 AGP 2026, 732pp) ingested locally; a Go Kart demo event proves multi-discipline support. |
| [startline-server](https://github.com/hungnv26/startline-server) | MCP server (9 tools) + web app + voice API + amendment diffs + ICS + vision captions, all on `:8095`. Runs as a launchd service. |
| [startline-ios](https://github.com/hungnv26/startline-ios) | SwiftUI client — Events / Timeline / Ask (EN+VI) / Settings + Siri App Intent. **Builds and runs on a physical iPhone.** |

**Backend deployment:** Option A — server on the Mac (launchd
`com.hung.startline`), reached over Tailscale. Mac Tailscale IP is set
in the app's Settings tab (the repo default is now a placeholder,
`http://your-server:8095`).

---

## Known issues / limitations

Carried forward deliberately — none block current use, all want attention later.

1. **iOS app is online-only.** Every screen needs the server reachable. At a
   track with no signal and no Tailscale relay, the app shows nothing. This is
   the biggest gap — see next-stage #1 (offline packs).
2. **Free-signing 7-day expiry.** The installed build stops launching after a
   week until re-run from Xcode. Fix is a paid Apple Developer account ($99/yr),
   which also unlocks TestFlight for other marshals.
3. **Server default URL is a placeholder.** After a rebuild, the app needs the
   real Tailscale IP typed into Settings once. Intended — keeps the repo clean.
4. **Timeline entries are long.** Raw schedule rows concatenate action +
   responsible + location into one string. Readable but dense; a parsed
   three-field layout would be cleaner (next-stage #4).
5. **`schedule_for` slug guess in the diff banner.** The iOS timeline derives an
   amendment's slug from its title by regex. It matches today's data but is
   fragile — the server should return the slug in `/api/schedule` instead.
6. **No auth on the API.** Fine on a private tailnet; a blocker before any
   public/VPS hosting. Add a bearer token if the backend ever moves off the Mac
   (Option B).
7. **Single-user.** One vault, no accounts, no per-user event lists. Correct for
   now; revisit only if this becomes a shared product.

---

## Next stage — iOS, in priority order

### 1. Offline event packs  ⭐ highest value
Download an event's data into the app so it works with zero signal.
- Add a server endpoint `GET /api/pack?event=CODE` returning a zip/JSON bundle:
  schedule entries per day, doc list, amendment diffs, captions.
- On "download event", store it locally; bundle SQLite (FTS5 is available in
  iOS's system SQLite) for on-device index search.
- Timeline, filter and index-search work offline; only `/ask` needs the network.
- This is the single feature that most differentiates the native app from the
  web app.

### 2. Live Activity (Lock Screen + Dynamic Island)
Show the current/next schedule entry all event day.
- ActivityKit; feed it from the offline pack so it survives signal loss.
- Marshals would keep this on their Lock Screen the whole shift. A web app
  can never do it.

### 3. Push notifications for amendments
"Amendment posted: Supercars race moved to 14:05."
- Needs an always-on watcher detecting new docs (points toward Option B / VPS)
  and APNs. Requires the paid developer account.
- Depends on a document-change detector on the server side (doesn't exist yet).

### 4. Timeline polish
- Parse schedule rows into time / action / responsible / location fields and
  lay them out (server-side change in `parse_timeline`, surfaced via the API).
- Doc browser screen: read any document, with the vision-captioned maps inline.
- Vietnamese UI labels (answers are already bilingual; chrome is English).

### 5. Distribution
- Decide free-signing vs paid account. If sharing with other marshals →
  TestFlight, which needs the $99/yr account.

---

## Backend follow-ups (startline-server)

- Return amendment `slug` in `/api/schedule` so clients don't regex the title
  (fixes limitation #5).
- `/api/pack` endpoint for offline packs (blocks next-stage #1).
- Document-change watcher on `raw/` → enables push (blocks next-stage #3).
- Optional bearer-token auth (blocks any move to Option B hosting).

---

## Gotchas for whoever picks this up

- **Don't move the directories.** `~/.claude.json` (MCP registration) and the
  launchd plist reference absolute paths to `~/startline-server` and
  `~/startline-vault`.
- **Never commit event documents.** `startline-vault/.gitignore` excludes them for
  a reason: they're accredited-officials material (copyright, real staff names,
  restricted-area maps). `events.example.json` is the public template.
- **Xcode project is generated.** Edit sources under `Startline/`, then
  `xcodegen generate`. The `.xcodeproj` is gitignored.
- **API key** is read from `ANTHROPIC_API_KEY`, then `EVENT_BRAIN_ENV_FILE`,
  then `~/collective-brain/.env.local`. Never in the repo.
- Full chronological build history lives in the Brain note
  the project build notes.
