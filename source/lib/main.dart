import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/locale_provider.dart';
import 'providers/theme_provider.dart';
import 'services/bag_store.dart';
import 'services/favourites_store.dart';
import 'services/pickup_history.dart';
import 'services/progress_store.dart';
import 'services/rewards_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()..load()),
        ChangeNotifierProvider(create: (_) => ProgressStore()..load()),
        ChangeNotifierProxyProvider<ProgressStore, BagStore>(
          create: (_) => BagStore()..load(),
          update: (_, progress, bag) => bag!..progress = progress,
        ),
        ChangeNotifierProvider(create: (_) => FavouritesStore()..load()),
        ChangeNotifierProvider(create: (_) => RewardsStore()..load()),
        ChangeNotifierProvider(create: (_) => PickupHistory()..load()),
      ],
      child: const EnvChallengesApp(),
    ),
  );
}
