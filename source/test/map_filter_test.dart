import 'package:environmental_challenges/core/l10n/app_strings.dart';
import 'package:environmental_challenges/features/map/map_screen.dart';
import 'package:environmental_challenges/models/recycling_center.dart';
import 'package:environmental_challenges/providers/locale_provider.dart';
import 'package:environmental_challenges/repositories/centers_repository.dart';
import 'package:environmental_challenges/services/location_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Repo implements CentersRepository {
  final List<RecyclingCenter> rows;
  _Repo(this.rows);
  @override
  Future<List<RecyclingCenter>> fetch() async => rows;
}

class _Loc implements LocationService {
  @override
  Future<UserPosition> current() async => const UserPosition(30.0, 31.0);
}

Widget wrap(Widget w) => ChangeNotifierProvider(create: (_) => LocaleProvider(), child: MaterialApp(home: w));
const ar = S(true);

// Test fixtures only. One place states plastic, one is listed as mixed, one states paper.
const plasticPlace = RecyclingCenter(id: 1, name: 'TEST plastic', lat: 30.01, lon: 31.0, source: 'fixture', materials: ['plastic']);
const mixedPlace = RecyclingCenter(id: 2, name: 'TEST mixed', lat: 30.02, lon: 31.0, source: 'fixture', materials: ['mixed']);
const paperPlace = RecyclingCenter(id: 3, name: 'TEST paper', lat: 30.03, lon: 31.0, source: 'fixture', materials: ['paper']);

void main() {
  testWidgets('a material filter shows confirmed places only, and mixed ones behind a switch', (t) async {
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrap(MapScreen(repository: _Repo([plasticPlace, mixedPlace, paperPlace]), location: _Loc(), showTiles: false)));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('center_marker')), findsNWidgets(3));

    await t.ensureVisible(find.byKey(const Key('mat_plastic')));
    await t.tap(find.byKey(const Key('mat_plastic')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('center_marker')), findsOneWidget, reason: 'only the place that states plastic');
    expect(t.widget<Text>(find.byKey(const Key('confirmed_count'))).data, contains('1'));
    expect(t.widget<Text>(find.byKey(const Key('mixed_count'))).data, contains('1'), reason: 'the mixed place is counted apart, never added');

    await t.tap(find.byKey(const Key('mixed_switch')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('center_marker')), findsOneWidget);
    expect(find.byKey(const Key('center_marker_mixed')), findsOneWidget, reason: 'a mixed place is drawn hollow');
    expect(find.byKey(const Key('mixed_header')), findsOneWidget);
  });

  testWidgets('a material no place confirms says so instead of showing mixed places as if they take it', (t) async {
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrap(MapScreen(repository: _Repo([plasticPlace, mixedPlace]), location: _Loc(), showTiles: false)));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('mat_glass')));
    await t.tap(find.byKey(const Key('mat_glass')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('no_confirmed')), findsOneWidget);
    expect(find.byKey(const Key('center_marker')), findsNothing);
    expect(find.byKey(const Key('center_marker_mixed')), findsNothing);
  });

  testWidgets('nearest first is the default order once location is known', (t) async {
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrap(MapScreen(repository: _Repo([paperPlace, plasticPlace, mixedPlace]), location: _Loc(), showTiles: false)));
    await t.pumpAndSettle();
    final tiles = t.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect((tiles.first.title as Text).data, 'TEST plastic');
    expect(find.byKey(const Key('nearest_toggle')), findsOneWidget);
  });
}
