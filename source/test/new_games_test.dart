import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:environmental_challenges/features/game/bale_game.dart';
import 'package:environmental_challenges/features/game/conveyor_game.dart';
import 'package:environmental_challenges/features/game/game_data.dart';
import 'package:environmental_challenges/providers/locale_provider.dart';

Widget wrap(Widget w) => ChangeNotifierProvider(create: (_) => LocaleProvider(), child: MaterialApp(home: w));

// Fixtures only: three items, two of them containers that must be washed first.
const items = [
  GameItem('Plastic water bottle', 'زجاجة مياه بلاستيك', 'plastic', 'shape:bottle', '', ''),
  GameItem('Aluminum soda can', 'علبة مشروب غازي ألومنيوم', 'metal', 'shape:can', '', ''),
  GameItem('Newspaper', 'جرنال', 'paper', '📰', '', ''),
];

void main() {
  testWidgets('the sorting line needs the wash station before a container goes in the bin', (t) async {
    await t.pumpWidget(wrap(const ConveyorGame(items: items, perItem: Duration(minutes: 5))));
    await t.pumpAndSettle();

    // skipping the wash on a bottle is a mistake
    await t.tap(find.byKey(const Key('conv_bin_plastic')));
    await t.pumpAndSettle();
    expect(t.widget<Text>(find.byKey(const Key('conv_score'))).data, contains('0'));

    // washing first, then the right bin, counts
    await t.tap(find.byKey(const Key('conv_wash')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('conv_bin_metal')));
    await t.pumpAndSettle();
    expect(t.widget<Text>(find.byKey(const Key('conv_score'))).data, contains('1'));

    // a newspaper needs no wash
    await t.tap(find.byKey(const Key('conv_bin_paper')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('conv_done')), findsOneWidget);
  });

  testWidgets('three blocks in a bay always resolve into a bale or a ruined bay, never nothing', (t) async {
    await t.pumpWidget(wrap(const BaleGame()));
    await t.pumpAndSettle();
    expect(t.widget<Text>(find.byKey(const Key('bale_score'))).data, contains('0'));
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const Key('bale_bay_0')));
      await t.pumpAndSettle();
    }
    final bales = int.parse(RegExp(r'\d+').firstMatch(t.widget<Text>(find.byKey(const Key('bale_score'))).data!)!.group(0)!);
    final ruined = int.parse(RegExp(r'\d+').firstMatch(t.widget<Text>(find.byKey(const Key('bale_ruined'))).data!)!.group(0)!);
    expect(bales + ruined, 1, reason: 'the bay resolves after three blocks');
  });
}
