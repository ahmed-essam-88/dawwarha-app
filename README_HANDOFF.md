# دوّرها (Environmental Challenges): source bundle, version 0.5.0+12

Android app (Flutter): waste scanner, education, games, prices, collection-centre map, pickup request, Arabic and English. Free-only project.
Read `TECHNICAL_RESULTS.md` (what is tested and what is not), `BUILD.md`, `THIRD_PARTY_NOTICES.md`.

Folders: `source/` (app source, assets, tests, the bundled model), `plugins/onnxruntime/` (patched Dart and Android glue), `scripts/` (build and library scripts), `ml_scripts/make_icon.py` (generates the app icon), `source/docs/source_records/el_salam_candidate.json` (a held map candidate that tests use as a dialog fixture; it is not on the map).

0.5.0+12 changes against 0.4.1+11: the map now covers Egypt — 130 verified recycling places in 26 governorates
(`source/assets/data/centers.json`), each row read from that place's own Google Maps listing and keeping that listing as
`source_url`, with category, address, phone and hours where the listing has them. The map screen gains a governorate
dropdown and a name search, and tapping a pin opens the place's own Google Maps page. The stale coverage line ("Cairo and
Alexandria only") is replaced with the real coverage and its read date. "AI" is gone from the app title and tagline.
Bekia and Plstka added to the reference facilities list, each with its own source page. CI now runs the app's test suite
before building (61 tests pass) and builds the `v2` branch for compile checks without releasing.

Docs: `docs/dawwarha-usage-guide.pdf` (bilingual usage guide, every screen and message), `docs/dawwarha-summary.pdf`,
`docs/dawwarha-feasibility.pdf`, and `docs/CENTRES.md` (where the centre data comes from and its caveat).

Known limits: low scanner accuracy on real photos, no organic or battery recognition, never tested on an Android phone by us.
Map places come from Google Maps listings, which Google's terms restrict re-using; docs/CENTRES.md records the issue and the
safe fix. A governorate with no verified place is empty on purpose. Arabic text needs a native read.
