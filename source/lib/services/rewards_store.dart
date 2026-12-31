import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/reward.dart';
import 'progress_store.dart';

class RewardsStore extends ChangeNotifier {
  static const storageKey = 'rewards_v1';
  static const catalogueAsset = 'assets/data/rewards.json';

  RewardCatalogue _catalogue = RewardCatalogue.empty;
  final List<Voucher> _vouchers = [];
  final Random _random = Random();

  RewardCatalogue get catalogue => _catalogue;
  List<Voucher> get vouchers => List.unmodifiable(_vouchers);
  List<Voucher> get unused => _vouchers.where((v) => !v.used).toList().reversed.toList();
  int get redeemedCount => _vouchers.length;

  Future<void> load() async {
    await loadCatalogue();
    try {
      final raw = (await SharedPreferences.getInstance()).getString(storageKey);
      if (raw != null) {
        final list = jsonDecode(raw);
        if (list is List) {
          _vouchers
            ..clear()
            ..addAll(list.whereType<Map>().map((m) => Voucher.fromJson(m.map((k, v) => MapEntry('$k', v)))));
        }
      }
    } catch (_) {
      _vouchers.clear();
    }
    notifyListeners();
  }

  Future<void> loadCatalogue({String? jsonText}) async {
    try {
      final text = jsonText ?? await rootBundle.loadString(catalogueAsset);
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) _catalogue = RewardCatalogue.fromJson(decoded);
    } catch (_) {
      _catalogue = RewardCatalogue.empty;
    }
    notifyListeners();
  }

  /// Pays for [reward] out of [progress] and returns the voucher, or null when
  /// the balance is short or the reward is not in the catalogue.
  Future<Voucher?> redeem(Reward reward, ProgressStore progress, {DateTime? now}) async {
    final after = await progress.spend(reward.cost);
    if (after == null) return null;
    final at = now ?? DateTime.now();
    final voucher = Voucher(
      code: Voucher.makeCode(at, _random.nextInt(1 << 30)),
      rewardId: reward.id,
      partnerAr: reward.partnerAr,
      partnerEn: reward.partnerEn,
      titleAr: reward.titleAr,
      titleEn: reward.titleEn,
      cost: reward.cost,
      createdAt: at.toIso8601String(),
    );
    _vouchers.add(voucher);
    notifyListeners();
    await _save();
    return voucher;
  }

  Future<void> markUsed(String code) async {
    for (final v in _vouchers) {
      if (v.code == code) v.used = true;
    }
    notifyListeners();
    await _save();
  }

  Future<void> clearHistory() async {
    _vouchers.clear();
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, jsonEncode(_vouchers.map((v) => v.toJson()).toList()));
    } catch (_) {
      // a full store must not break the screen
    }
  }
}
