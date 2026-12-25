import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:environmental_challenges/features/bag/bag_screen.dart';
import 'package:environmental_challenges/features/guide/disposal_data.dart';
import 'package:environmental_challenges/features/guide/guide_screen.dart';
import 'package:environmental_challenges/features/map/map_screen.dart';
import 'package:environmental_challenges/features/pickup/history_screen.dart';
import 'package:environmental_challenges/models/bag.dart';
import 'package:environmental_challenges/models/pickup_ticket.dart';
import 'package:environmental_challenges/models/recycling_center.dart';
import 'package:environmental_challenges/providers/locale_provider.dart';
import 'package:environmental_challenges/repositories/centers_repository.dart';
import 'package:environmental_challenges/services/bag_store.dart';
import 'package:environmental_challenges/services/favourites_store.dart';
import 'package:environmental_challenges/services/pickup_history.dart';
import 'package:environmental_challenges/services/progress_store.dart';

class _Repo implements CentersRepository {
  final List<RecyclingCenter> rows;
  _Repo(this.rows);
  @override
  Future<List<RecyclingCenter>> fetch() async => rows;
}

const plasticPlace = RecyclingCenter(id: 1, name: 'TEST plastic', lat: 30.01, lon: 31.0, source: 'fixture', materials: ['plastic']);
const paperPlace = RecyclingCenter(id: 2, name: 'TEST paper', lat: 30.02, lon: 31.0, source: 'fixture', materials: ['paper']);

Widget wrap(Widget w, {List<ChangeNotifierProvider> extra = const []}) => MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => LocaleProvider()), ...extra],
      child: MaterialApp(home: w),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the bag', () {
    test('adds up per material and drops the oldest weigh-in past the cap', () {
      var b = Bag.empty;
      final now = DateTime(2026, 12, 25);
      b = b.add('plastic', 3, now).add('paper', 2, now).add('plastic', 1.5, now);
      expect(b.totalKg, 6.5);
      expect(b.kgOf('plastic'), 4.5);
      expect(b.kgOf('paper'), 2);
      for (var i = 0; i < Bag.maxEntries + 10; i++) {
        b = b.add('metal', 1, now);
      }
      expect(b.entries.length, Bag.maxEntries);
    });

    test('reaching 10 kg of one material earns the full bag badge', () async {
      final progress = ProgressStore();
      final bag = BagStore()..progress = progress;
      await bag.add('plastic', 6);
      expect(progress.state.hasFlag('bag10'), isFalse);
      await bag.add('plastic', 4);
      expect(progress.state.hasFlag('bag10'), isTrue);
    });

    testWidgets('typing a weight shows it in the total', (t) async {
      final store = BagStore();
      await t.pumpWidget(wrap(BagScreen(store: store)));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('bag_kg')), '3');
      await t.tap(find.byKey(const Key('bag_add')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const Key('bag_total'))).data, contains('3'));
      expect(store.bag.totalKg, 3);
    });

    testWidgets('a weight of zero is refused instead of quietly stored', (t) async {
      final store = BagStore();
      await t.pumpWidget(wrap(BagScreen(store: store)));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('bag_kg')), '0');
      await t.tap(find.byKey(const Key('bag_add')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('bag_error')), findsOneWidget);
      expect(store.bag.isEmpty, isTrue);
    });
  });

  group('where does this go', () {
    test('every shipped item names a bin that has a label', () {
      for (final i in disposalItems) {
        expect(disposalBins.contains(i.bin), isTrue, reason: '${i.ar} has bin ${i.bin}');
        expect(i.noteAr.isNotEmpty && i.noteEn.isNotEmpty, isTrue);
      }
    });

    testWidgets('search narrows the list, and a miss says so', (t) async {
      await t.pumpWidget(wrap(const GuideScreen()));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('guide_search')), 'بطارية');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('guide_item_0')), findsOneWidget);
      expect(find.byKey(const Key('guide_item_2')), findsNothing, reason: 'two battery items, no third');
      await t.enterText(find.byKey(const Key('guide_search')), 'حاجة مش موجودة');
      await t.pumpAndSettle();
      expect(find.byKey(const Key('guide_empty')), findsOneWidget);
    });
  });

  group('favourites', () {
    test('a saved place is keyed on its name and coordinate, not its row number', () {
      final f = FavouritesStore();
      expect(FavouritesStore.keyFor(plasticPlace), FavouritesStore.keyFor(plasticPlace));
      expect(FavouritesStore.keyFor(plasticPlace) == FavouritesStore.keyFor(paperPlace), isFalse);
    });

    testWidgets('the favourites filter leaves only the saved place on the map', (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      final fav = FavouritesStore();
      await fav.toggle(plasticPlace);
      await t.pumpWidget(wrap(MapScreen(repository: _Repo([plasticPlace, paperPlace]), showTiles: false, favourites: fav)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('center_marker')), findsNWidgets(2));
      await t.tap(find.byKey(const Key('fav_filter')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('center_marker')), findsOneWidget);
    });
  });

  group('pickup history', () {
    test('a ticket keeps what was sent and the status the user sets', () async {
      final h = PickupHistory();
      final t1 = await h.add(material: 'plastic', kg: 4, items: 2);
      expect(h.tickets.first.status, TicketStatus.sent);
      await h.setStatus(t1.id, TicketStatus.done);
      expect(h.tickets.first.status, TicketStatus.done);
      await h.remove(t1.id);
      expect(h.tickets, isEmpty);
    });

    testWidgets('marking a request done pays the done points once', (t) async {
      final h = PickupHistory();
      final p = ProgressStore();
      final ticket = await h.add(material: 'plastic', kg: 4, items: 2);
      await t.pumpWidget(wrap(PickupHistoryScreen(history: h, progress: p)));
      await t.pumpAndSettle();
      await t.tap(find.byKey(Key('ticket_menu_${ticket.id}')));
      await t.pumpAndSettle();
      await t.tap(find.text('تم').last);
      await t.pumpAndSettle();
      expect(h.tickets.first.status, TicketStatus.done);
      expect(p.state.counter('pickupDone'), 1);
    });

    testWidgets('no tickets shows the empty state', (t) async {
      await t.pumpWidget(wrap(PickupHistoryScreen(history: PickupHistory(), progress: ProgressStore())));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('history_empty')), findsOneWidget);
    });
  });
}
