import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:environmental_challenges/features/rewards/rewards_screen.dart';
import 'package:environmental_challenges/models/progress.dart';
import 'package:environmental_challenges/models/reward.dart';
import 'package:environmental_challenges/providers/locale_provider.dart';
import 'package:environmental_challenges/services/progress_store.dart';
import 'package:environmental_challenges/services/rewards_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final day = DateTime(2026, 12, 31, 12);

  group('spending points', () {
    test('a reward cannot be paid for with more points than the balance holds', () {
      var s = ProgressState.empty();
      s = s.award(ProgressAction.scanConfirmed, day).$1;
      s = s.award(ProgressAction.gameWin, day).$1;
      expect(s.points, 20);
      expect(s.spend(21), isNull, reason: 'nothing is taken when the balance is short');
      expect(s.spend(0), isNull);
      final after = s.spend(20);
      expect(after, isNotNull);
      expect(after!.points, 0);
      expect(after.spent, 20);
    });

    test('spending never takes a level away, because the level follows lifetime points', () {
      var s = ProgressState.empty();
      for (var i = 0; i < 10; i++) {
        for (var j = 0; j < 6; j++) {
          s = s.award(ProgressAction.scanConfirmed, DateTime(2026, 12, 1 + i, 10)).$1;
        }
      }
      expect(s.points, 300);
      final levelBefore = s.level.en;
      final after = s.spend(250)!;
      expect(after.points, 50);
      expect(after.earned, 300);
      expect(after.level.en, levelBefore);
      expect(after.pointsToNextLevel, s.pointsToNextLevel);
    });

    test('spent points survive a save and load', () {
      final s = ProgressState.empty().award(ProgressAction.gameWin, day).$1.spend(10)!;
      final back = ProgressState.fromJson(s.toJson());
      expect(back.points, 5);
      expect(back.spent, 10);
      expect(back.earned, 15);
    });
  });

  test('a voucher code has a fixed shape and avoids characters that read as digits', () {
    final code = Voucher.makeCode(DateTime(2026, 12, 31, 12, 30), 123456789);
    expect(code.startsWith('DW-'), isTrue);
    expect(code.split('-').length, 4);
    expect(code.length, 16);
    for (final bad in ['0', 'O', '1', 'I']) {
      expect(code.substring(3).contains(bad), isFalse, reason: 'code $code contains $bad');
    }
  });

  test('the catalogue shipped in the app parses and every live reward has a cost and a title', () async {
    final text = await rootBundle.loadString('assets/data/rewards.json');
    final catalogue = RewardCatalogue.fromJson(jsonDecode(text) as Map<String, dynamic>);
    expect(catalogue.rewards.length, greaterThan(0));
    expect(catalogue.available, isNotEmpty);
    for (final r in catalogue.available) {
      expect(r.cost, greaterThan(0), reason: r.id);
      expect(r.titleAr.isNotEmpty, isTrue, reason: r.id);
      expect(r.titleEn.isNotEmpty, isTrue, reason: r.id);
    }
    for (var i = 1; i < catalogue.available.length; i++) {
      expect(catalogue.available[i - 1].cost <= catalogue.available[i].cost, isTrue, reason: 'sorted by cost');
    }
  });

  test('redeeming takes the points and keeps a code on the phone', () async {
    SharedPreferences.setMockInitialValues({});
    final progress = ProgressStore();
    await progress.load();
    final store = RewardsStore();
    await store.loadCatalogue(jsonText: sampleCatalogue);

    final reward = store.catalogue.available.first;
    expect(reward.cost, 50);
    expect(await store.redeem(reward, progress), isNull, reason: 'no points yet');

    var when = DateTime(2026, 12, 1, 10);
    progress.clock = () => when;
    for (var i = 0; i < 4; i++) {
      when = DateTime(2026, 12, 1 + i, 10);
      await progress.record(ProgressAction.pickupSent);
    }
    final balance = progress.state.points;
    expect(balance, greaterThanOrEqualTo(reward.cost));

    final voucher = await store.redeem(reward, progress, now: day);
    expect(voucher, isNotNull);
    expect(progress.state.points, balance - reward.cost);
    expect(store.vouchers.length, 1);
    expect(store.unused.length, 1);

    await store.markUsed(voucher!.code);
    expect(store.unused, isEmpty);
    expect(store.vouchers.first.used, isTrue);
  });

  testWidgets('the rewards screen shows the balance and the catalogue', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final progress = ProgressStore();
    await progress.load();
    final store = RewardsStore();
    await store.loadCatalogue(jsonText: sampleCatalogue);
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: progress),
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ],
      child: const MaterialApp(home: RewardsScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rewards_balance')), findsOneWidget);
    expect(find.byKey(const Key('reward_test_1')), findsOneWidget);
    expect(find.byKey(const Key('reward_test_2')), findsNothing, reason: 'an inactive reward is not offered');
    expect(find.byKey(const Key('rewards_no_history')), findsOneWidget);
  });
}

const sampleCatalogue = '''
{
  "note_ar": "ملاحظة",
  "note_en": "note",
  "rewards": [
    {"id": "test_1", "partner_ar": "شريك", "partner_en": "Partner", "title_ar": "خصم", "title_en": "Discount", "cost": 50, "icon": "percent"},
    {"id": "test_2", "partner_ar": "شريك", "partner_en": "Partner", "title_ar": "هدية", "title_en": "Gift", "cost": 200, "icon": "gift", "active": false}
  ]
}
''';
