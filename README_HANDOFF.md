# دوّرها (Environmental Challenges): source bundle, version 0.9.0+15
0.9.0+15 changes against 0.8.0+14: a rewards system on top of the existing points, levels, ten badges and daily streak. The owner
defines the rewards in one file, `source/assets/data/rewards.json`, which is read on the phone and needs no internet; the rewards
screen (`source/lib/features/rewards/rewards_screen.dart`, reachable from Home and from the progress screen) lists them cheapest
first, refuses a reward the balance cannot pay for, takes the points on confirmation, and makes a code of the form
`DW-XXX-XXXX-XXXX` from an alphabet without 0, 1, O or I so it can be read out loud. Codes are kept on the phone under the
`rewards_v1` key with the reward, partner, cost and date, can be copied or shared, and can be marked used. Spending points no
longer touches the level: the level now follows lifetime points (`points + spent`), so redeeming never demotes the user.
`docs/rewards-0.9.md` explains the economy, the catalogue format and the limits (the code is a claim ticket, not a payment).
The scanner is retrained on freely licensed data only (TrashNet MIT, RealWaste CC BY 4.0, viola77data Apache-2.0), with the
0.8.0 model measured on the identical held-out split for comparison; the numbers and the per-class table are in
`docs/classifier-0.9.0.md`. Training runs on GitHub Actions (`Train scanner` workflow, `ml_scripts/train_clean.py`), because it
needs a few hours of CPU. 105 tests pass (7 of them new for the rewards rules, the code shape, the shipped catalogue and the screen).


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
