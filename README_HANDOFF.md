# دوّرها (Environmental Challenges): source bundle, version 0.6.0+13

Android app (Flutter): waste scanner, education, games, prices, collection-centre map, pickup request, Arabic and English. Free-only project.
Read `TECHNICAL_RESULTS.md` (what is tested and what is not), `BUILD.md`, `THIRD_PARTY_NOTICES.md`.

Folders: `source/` (app source, assets, tests, the bundled model), `plugins/onnxruntime/` (patched Dart and Android glue), `scripts/` (build and library scripts), `ml_scripts/make_icon.py` (generates the app icon), `source/docs/source_records/el_salam_candidate.json` (a held map candidate that tests use as a dialog fixture; it is not on the map).

0.6.0+13 changes against 0.5.0+12: points, levels, ten badges and a daily streak with a banked grace day
(`source/lib/models/progress.dart`, `services/progress_store.dart`, `features/progress/`); a money calculator that turns the
sourced price ranges into a range and names any row it cannot price per kg (`features/calculator/`, `models/worth.dart`);
a material filter on the map with three honest states — a place that states a material, a place listed as mixed and never
shown as accepting it, and nothing said — with the confirmed and mixed counts kept apart, plus nearest-first sorting and the
distance on every row (`features/map/map_screen.dart`); two new game mechanics, «خط الفرز» with a wash station and
«اكبس البالة» where mixing ruins the bale; a pickup-day reminder scheduled on the phone (inexact alarms, the Android 13
notification permission asked when the reminder is set, boot receiver declared, core library desugaring on); and a dark
theme with a remembered choice. 84 tests pass, including the points caps, the streak break, the calculator's range, the
map's three filter states and the two new games.

0.5.0+12 changes against 0.4.1+11: the map now covers Egypt — 130 verified recycling places in 26 governorates
(`source/assets/data/centers.json`), each row read from that place's own Google Maps listing and keeping that listing as
`source_url`, with category, address, phone and hours where the listing has them. The map screen gains a governorate
dropdown and a name search, and tapping a pin opens the place's own Google Maps page. The stale coverage line ("Cairo and
Alexandria only") is replaced with the real coverage and its read date. "AI" is gone from the app title and tagline.
Bekia and Plstka added to the reference facilities list, each with its own source page. CI now runs the app's test suite
before building (61 tests pass) and builds the `v2` branch for compile checks without releasing.

Docs, 0.6.0, Arabic only (he asked for no English half):
- `docs/dawwarha-usage-guide-0.6.0.pdf` - 26 pages, every screen and every message, with a real screenshot of each screen.
- `docs/dawwarha-project-0.6.0.pdf` - 7 pages: the project document (title, field, summary, problem, solution, users, competitors, data sources, limits, build cost).
- `docs/dawwarha-feasibility-0.6.0.pdf` - 6 pages: cost, risks, plan, success measures.
- `docs/shots/` - the 44 screenshots as separate images, 720 px wide.
- `docs/CENTRES.md` - where the centre data comes from and the Google-terms caveat.
- `docs/ideas-0.7.md` - what three models suggested for the next version, and which said what.
- `docs/ar/` - the HTML and CSS that produce the three documents, so they can be regenerated.

The unversioned names (`docs/dawwarha-usage-guide.pdf`, `docs/dawwarha-project.pdf`, `docs/dawwarha-feasibility.pdf`) hold the same files, kept so links already sent keep working.

Known limits: the points, streak and badges are stored on the phone only, so a new phone starts again (no account, no
server, and nothing is uploaded). The reminder is a local notification, so a phone whose maker kills background work can
still miss it; it is scheduled inexact on purpose. Scanner accuracy on real photos, no organic or battery recognition, never tested on an Android phone by us.
Map places come from Google Maps listings, which Google's terms restrict re-using; docs/CENTRES.md records the issue and the
safe fix. A governorate with no verified place is empty on purpose. Arabic text needs a native read.
