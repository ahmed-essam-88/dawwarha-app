import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/recycling_center.dart';

/// Places the user saved. Keyed on the name and the coordinate rather than the
/// row number, so a data update does not silently move a favourite to another
/// place.
class FavouritesStore extends ChangeNotifier {
  static const storageKey = 'favourites_v1';

  Set<String> _keys = {};
  Set<String> get keys => _keys;

  static String keyFor(RecyclingCenter c) =>
      '${c.name}|${c.lat.toStringAsFixed(5)},${c.lon.toStringAsFixed(5)}';

  bool contains(RecyclingCenter c) => _keys.contains(keyFor(c));

  Future<void> load() async {
    try {
      _keys = ((await SharedPreferences.getInstance()).getStringList(storageKey) ?? const []).toSet();
    } catch (_) {
      _keys = {};
    }
    notifyListeners();
  }

  Future<bool> toggle(RecyclingCenter c) async {
    final k = keyFor(c);
    final added = !_keys.contains(k);
    if (added) {
      _keys.add(k);
    } else {
      _keys.remove(k);
    }
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setStringList(storageKey, _keys.toList());
    } catch (_) {
      // the change still applies for this session
    }
    return added;
  }
}
