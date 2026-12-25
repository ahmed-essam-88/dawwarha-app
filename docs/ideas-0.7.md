# Ideas for 0.7.0, and where they came from

Gathered on 25 Dec 2026, after 0.6.0 shipped. Three models were asked the same
question: what should a free, offline-first recycling app for Egyptian
households add next. Nothing here is committed work; it is the input list.

## Muse (muse.ai, his account, signed in)

- Must-have set: bag/inventory accumulating kg per material; pickup history with a
  user-set status; favourites plus call/WhatsApp on each centre; a searchable
  "where does this go?" guide; report or suggest a centre; an "last updated" date
  on prices and places.
- Two new mechanics: a sorting line with a wash station, and a bale press.
- Economy and filter rules that 0.6.0 already implements.
- Said to skip: accounts, social feed, leaderboards, payments, collector tracking.

## Gemini (gemini.google.com, his Google account, signed in)

1. Offline pickup log and payout ledger: completed pickups, estimated vs actual
   weight, running EGP totals, local storage with CSV/PDF export.
2. Resin and packaging code decoder: resin codes 1-7, bottle and can preparation
   rules, and what is actually buyable locally, all offline.
3. Interactive household sorting checklist: rinse, flatten, separate caps, per bag,
   before a pickup request is shared.
4. Bag-threshold reminder: a local nudge when logged weight crosses a threshold the
   user set.
5. Home-screen widget and quick-scan shortcut.
6. Shareable "bag receipt" cards: kg diverted, streak and EGP range as a bilingual
   image for WhatsApp and social.
7. Household or room-mate weekly targets with a shareable completion summary, no
   accounts.
8. Change the calculator: keep the range but add a clean vs mixed/wet toggle and say
   that collectors deduct for moisture and non-recyclables.
9. Mistakes to avoid: treating a static price list as a promise; over-indexing on
   scanner accuracy for edge cases; adding friction before the first share.

## ChatGPT (chatgpt.com, signed out, free tier)

- Priority: an offline recycling guide, and a preparation assistant (what to do to
  an item before it goes out).
- Habit framing: reward preparing recyclables, completing a sorting session,
  finding a verified location and finishing a weekly challenge, not opening the app.
  "Help a household recycle one more thing correctly every week" as the product
  sentence.
- Do not award points for scanning the same item repeatedly.
- Avoid gamification without real-world value, unreliable location claims, and
  feature overload: keep the journey identify, prepare, find where, track progress.
- Ideas included QR-based challenges and weekly challenges for younger users.

## My own, and main's two

- Offline map tiles for the governorates a user browses (main's idea): the map is
  the only part that needs a connection today.
- A kilograms-per-material chart over time, shareable as an image (main's idea).
- Preparation rules attached to the scanner result ("rinse this, keep the cap off")
  rather than a separate screen.
- A "last verified" line on each centre, which the data already supports.
