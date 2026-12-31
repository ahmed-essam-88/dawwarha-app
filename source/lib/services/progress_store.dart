import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/progress.dart';

/// Keeps the user's points, streak and badges on this phone only.
/// There is no account and no server: losing the phone loses the progress,
/// which the profile screen says in plain words.
class ProgressStore extends ChangeNotifier {
  static const storageKey = 'progress_v1';

  ProgressState _state = ProgressState.empty();
  ProgressState get state => _state;

  bool _ready = false;
  bool get ready => _ready;

  /// Replaced in tests so the rules can be checked against a fixed clock.
  DateTime Function() clock = DateTime.now;

  Future<void> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(storageKey);
      if (raw != null) _state = ProgressState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      _state = ProgressState.empty();
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      await (await SharedPreferences.getInstance()).setString(storageKey, jsonEncode(_state.toJson()));
    } catch (_) {
      // A full or broken store must not break the screen the user is on.
    }
  }

  /// Awards the action and returns the points it earned (0 when a cap refused it).
  Future<int> record(ProgressAction action, {String? id, bool perfect = false}) async {
    final (next, awarded) = _state.award(action, clock(), id: id, perfect: perfect);
    if (identical(next, _state)) return 0;
    _state = next;
    notifyListeners();
    await _save();
    return awarded;
  }

  /// Takes [cost] points for a reward. Returns the new state, or null when the
  /// balance is too low and nothing was taken.
  Future<ProgressState?> spend(int cost) async {
    final next = _state.spend(cost);
    if (next == null) return null;
    _state = next;
    notifyListeners();
    await _save();
    return next;
  }

  Future<void> recordMoneyCalculatorUse() async {
    final (next, _) = _state.useMoneyCalculator(clock());
    _state = next;
    notifyListeners();
    await _save();
  }

  Future<void> setFlag(String flag) async {
    final next = _state.setFlag(flag);
    if (identical(next, _state)) return;
    _state = next;
    notifyListeners();
    await _save();
  }

  Future<void> reset() async {
    _state = ProgressState.empty();
    notifyListeners();
    await _save();
  }
}
