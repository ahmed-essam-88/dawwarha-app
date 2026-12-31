# Points and rewards (0.9.0)

The app already had points, levels, ten badges and a daily streak. 0.9.0 adds the
spending side: a catalogue of rewards, redeeming points for one, a code kept on the
phone, and a history of what was redeemed.

## Where the code is

| File | What it does |
|---|---|
| `source/lib/models/progress.dart` | the points economy, and now `spend(cost)` plus the `spent` total |
| `source/lib/services/progress_store.dart` | saves the points state on the phone, and `spend()` |
| `source/lib/models/reward.dart` | `Reward`, `RewardCatalogue`, `Voucher` and the code generator |
| `source/lib/services/rewards_store.dart` | loads the catalogue, redeems, keeps vouchers, marks one used |
| `source/lib/features/rewards/rewards_screen.dart` | the screen |
| `source/assets/data/rewards.json` | the catalogue itself |
| `source/test/rewards_test.dart` | the rules, the code shape, the shipped catalogue, and the screen |

## Points

Earning is unchanged: a confirmed scan is 5 points (6 a day), correcting the scanner 3
(5 a day), a lesson 10 once each, a won game level 15 (3 a day), a replay 2 (3 a day),
the daily challenge 20, a pickup request 50 (1 a week), a pickup marked done 30 (1 a day),
reporting a place 25 (2 a week).

Spending takes points out of the balance but not out of the level: the level is worked
out from `points + spent`, so redeeming a reward never demotes the user. `spent` is
saved with the rest of the state, and the rewards screen shows it.

## The catalogue

`source/assets/data/rewards.json` is read from the phone at start, so rewards work with
no internet. Each entry:

```json
{
  "id": "partner_shop_10",
  "partner_ar": "…", "partner_en": "…",
  "title_ar": "…", "title_en": "…",
  "detail_ar": "…", "detail_en": "…",
  "cost": 500,
  "icon": "percent",
  "active": true
}
```

`icon` is one of `certificate`, `star`, `percent`, `truck`, `leaf`, `gift`. Setting
`active` to false hides a reward without deleting it. The top-level `note_ar` / `note_en`
are shown under the list. Rewards are listed cheapest first.

The shipped catalogue has six entries: three in-app ones (a sorting certificate, a
recycling-hero title, a large pickup request) and three partner discounts whose partner
name is a placeholder the app owner replaces with the real shop. The note in the file
says so in both languages. Points have no cash value and the app says that on the screen.

## Redeeming

1. The user taps a reward. Below the balance the app says how many points are missing.
2. A confirmation dialog names the reward and the cost.
3. On confirm the points are taken and a code is made:
   `DW-<3 characters>-<4 characters>-<4 characters>`, from an alphabet with no 0, 1, O
   or I so it can be read out loud.
4. The code is shown once in a dialog with copy and share, and it stays in the history
   with the reward, the partner, the cost and the date.
5. The user marks it used when the shop takes it.

Everything is stored on the phone under the `rewards_v1` key. Nothing is sent anywhere,
there is no account, and a new phone starts with no history.

## Limits, stated plainly

- The code is a claim ticket, not a payment. Nothing stops a user from showing the same
  code twice; the shop is what enforces it, and the "used" mark is the user's own note.
- The app cannot confirm that a partner exists or honours a reward. That is the owner's
  job when he edits the catalogue.
- Losing the phone loses the points and the codes.
- No points are bought, sold or transferred, and there is no way to turn points into money.
