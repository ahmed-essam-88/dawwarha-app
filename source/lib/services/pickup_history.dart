import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pickup_ticket.dart';

/// The requests the user sent, kept on the phone. There is no server to ask,
/// so the status is whatever the user set it to.
class PickupHistory extends ChangeNotifier {
  static const storageKey = 'pickup_history_v1';
  static const maxTickets = 100;

  List<PickupTicket> _tickets = [];
  List<PickupTicket> get tickets => List.unmodifiable(_tickets);

  DateTime Function() clock = DateTime.now;

  Future<void> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(storageKey);
      if (raw != null) {
        _tickets = [for (final r in jsonDecode(raw) as List) PickupTicket.fromJson(r as Map<String, dynamic>)];
      }
    } catch (_) {
      _tickets = [];
    }
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      await (await SharedPreferences.getInstance())
          .setString(storageKey, jsonEncode([for (final t in _tickets) t.toJson()]));
    } catch (_) {
      // a full store must not break the screen
    }
  }

  Future<PickupTicket> add({required String material, required double kg, required int items}) async {
    final now = clock();
    final ticket = PickupTicket(
      id: '${now.microsecondsSinceEpoch}',
      material: material,
      kg: kg,
      items: items,
      at: now,
    );
    _tickets = [ticket, ..._tickets].take(maxTickets).toList();
    notifyListeners();
    await _save();
    return ticket;
  }

  Future<void> setStatus(String id, TicketStatus status) async {
    _tickets = [for (final t in _tickets) t.id == id ? t.withStatus(status) : t];
    notifyListeners();
    await _save();
  }

  Future<void> remove(String id) async {
    _tickets = [for (final t in _tickets) if (t.id != id) t];
    notifyListeners();
    await _save();
  }
}
