// Renders the 0.7.0 screens to PNGs for the documentation. Not a behavioural
// test: it exists so the guide shows the app as it actually draws.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:environmental_challenges/core/theme/app_theme.dart';
import 'package:environmental_challenges/features/bag/bag_screen.dart';
import 'package:environmental_challenges/features/guide/guide_screen.dart';
import 'package:environmental_challenges/features/pickup/history_screen.dart';
import 'package:environmental_challenges/providers/locale_provider.dart';
import 'package:environmental_challenges/providers/theme_provider.dart';
import 'package:environmental_challenges/services/bag_store.dart';
import 'package:environmental_challenges/services/pickup_history.dart';
import 'package:environmental_challenges/services/progress_store.dart';

const out = '/tmp/shots07';

Future<void> loadFonts() async {
  Future<void> one(String family, List<String> paths) async {
    final l = FontLoader(family);
    for (final p in paths) {
      l.addFont(Future.value(ByteData.view(File(p).readAsBytesSync().buffer)));
    }
    await l.load();
  }

  await one('NotoSans', ['assets/fonts/NotoSans-Regular.ttf', 'assets/fonts/NotoSans-Bold.ttf']);
  await one('NotoNaskh', ['assets/fonts/NotoNaskhArabic-Regular.ttf', 'assets/fonts/NotoNaskhArabic-Bold.ttf']);
  await one('NotoEmoji', ['assets/fonts/NotoEmoji.ttf']);
  const icons = '/tmp/fl/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(icons).existsSync()) await one('MaterialIcons', [icons]);
}

void main() {
  setUpAll(() async {
    Directory(out).createSync(recursive: true);
    await loadFonts();
  });

  Future<void> shoot(WidgetTester t, String name, Widget screen, {List<ChangeNotifierProvider> extra = const [], Future<void> Function(WidgetTester)? after}) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(1080, 2200);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ...extra,
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: screen,
        ),
      ),
    ));
    await t.pumpAndSettle();
    if (after != null) {
      await after(t);
      await t.pumpAndSettle();
    }
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('bag', (t) async {
    final store = BagStore();
    await shoot(t, '01_bag', BagScreen(store: store), after: (t) async {
      await store.add('plastic', 4.5);
      await store.add('paper', 2);
      await store.add('metal', 1);
      await t.pump();
    });
  });

  testWidgets('guide', (t) async {
    await shoot(t, '02_guide', const GuideScreen(), after: (t) async {
      await t.enterText(find.byKey(const Key('guide_search')), 'بطارية');
    });
  });

  testWidgets('history', (t) async {
    final h = PickupHistory();
    await shoot(t, '03_history', PickupHistoryScreen(history: h, progress: ProgressStore()), after: (t) async {
      await h.add(material: 'plastic', kg: 4, items: 2);
      await t.pump();
    });
  });
}
