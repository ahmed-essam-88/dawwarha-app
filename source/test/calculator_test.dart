import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:environmental_challenges/features/calculator/calculator_screen.dart';
import 'package:environmental_challenges/models/waste_price.dart';
import 'package:environmental_challenges/models/worth.dart';
import 'package:environmental_challenges/providers/locale_provider.dart';
import 'package:environmental_challenges/repositories/prices_repository.dart';

class _Repo implements PricesRepository {
  final List<WastePrice> rows;
  _Repo(this.rows);
  @override
  Future<List<WastePrice>> fetch() async => rows;
}

void main() {
  final plastic = WastePrice('plastic', 'Hard plastic (scrap)', 'بلاستيك صلب', 18, 18.5, 'EGP', DateTime(2026, 11, 14), 'source A');
  final glassNoUnit = WastePrice('glass', 'Glass (list)', 'زجاج (قايمة)', 2, 3, 'EGP', DateTime(2026, 11, 1), 'source B',
      null, null, null, false, true);

  test('the total is a range, and a row without a per-kg unit is named instead of guessed', () {
    final total = WorthTotal.compute([WorthLine(plastic, 2), WorthLine(glassNoUnit, 5)]);
    expect(total.min, 36);
    expect(total.max, 37);
    expect(total.used, [plastic]);
    expect(total.excluded, [glassNoUnit]);
    expect(total.latest, DateTime(2026, 11, 14));
  });

  test('zero and empty weights add nothing', () {
    expect(WorthTotal.compute([WorthLine(plastic, 0)]).hasValue, isFalse);
    expect(WorthTotal.compute(const []).hasValue, isFalse);
  });

  testWidgets('typing weights and pressing calculate shows the range and the excluded row', (t) async {
    await t.pumpWidget(ChangeNotifierProvider(
      create: (_) => LocaleProvider(),
      child: MaterialApp(home: CalculatorScreen(repository: _Repo([plastic, glassNoUnit]))),
    ));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('calc_kg_plastic|Hard plastic (scrap)')), '2');
    await t.enterText(find.byKey(const Key('calc_kg_glass|Glass (list)')), '5');
    await t.tap(find.byKey(const Key('calc_go')));
    await t.pumpAndSettle();
    final result = t.widget<Text>(find.descendant(of: find.byKey(const Key('calc_result')), matching: find.byType(Text)).first);
    expect(result.data, contains('36'));
    expect(result.data, contains('37'));
    expect(find.byKey(const Key('calc_excluded')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const Key('calc_excluded'))).data, contains('زجاج'));
  });

  testWidgets('calculate with no weights says so instead of showing a fake zero', (t) async {
    await t.pumpWidget(ChangeNotifierProvider(
      create: (_) => LocaleProvider(),
      child: MaterialApp(home: CalculatorScreen(repository: _Repo([plastic]))),
    ));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('calc_go')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('calc_nothing')), findsOneWidget);
    expect(find.byKey(const Key('calc_result')), findsNothing);
  });
}
