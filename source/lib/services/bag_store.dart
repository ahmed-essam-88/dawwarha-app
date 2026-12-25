import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bag.dart';
import 'progress_store.dart';

/// Keeps the bag on this phone. Adding to it is what earns the «كيس مليان»
/// badge once a single material reaches 10 kg.
class BagStore extends ChangeNotifier {
  static const storageKey = 'bag_v1';

  Bag _bag = Bag.empty;
  Bag get bag => _bag;

  bool _ready = false;
  bool get ready => _ready;

  ProgressStore? progress;
  DateTime Function() clock = DateTime.now;

  Future<void> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(storageKey);
      if (raw != null) _bag = Bag.fromJson(jsonDecode(raw) as List);
    } catch (_) {
      _bag = Bag.empty;
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      await (await SharedPreferences.getInstance()).setString(storageKey, jsonEncode(_bag.toJson()));
    } catch (_) {
      // a full store must not break the screen
    }
  }

  Future<void> add(String material, double kg) async {
    if (kg <= 0) return;
    _bag = _bag.add(material, kg, clock());
    notifyListeners();
    await _save();
    if (_bag.kgOf(material) >= 10) await progress?.setFlag('bag10');
  }

  Future<void> removeAt(int index) async {
    _bag = _bag.removeAt(index);
    notifyListeners();
    await _save();
  }

  Future<void> clear() async {
    _bag = _bag.clear();
    notifyListeners();
    await _save();
  }
}
