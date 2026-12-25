/// The bag: what the user has ready to hand in, material by material.
/// Kept as a list of weigh-ins so the totals can be shown per material and the
/// last entries can be taken out again.
library;

class BagEntry {
  final String material;
  final double kg;
  final DateTime at;
  const BagEntry(this.material, this.kg, this.at);

  Map<String, dynamic> toJson() => {'m': material, 'kg': kg, 'at': at.toIso8601String()};

  static BagEntry fromJson(Map<String, dynamic> j) =>
      BagEntry(j['m'] as String, (j['kg'] as num).toDouble(), DateTime.parse(j['at'] as String));
}

class Bag {
  final List<BagEntry> entries;
  const Bag(this.entries);

  static const empty = Bag(<BagEntry>[]);
  static const maxEntries = 300;

  double get totalKg => entries.fold(0.0, (a, e) => a + e.kg);

  double kgOf(String material) => entries.where((e) => e.material == material).fold(0.0, (a, e) => a + e.kg);

  Map<String, double> get byMaterial {
    final out = <String, double>{};
    for (final e in entries) {
      out[e.material] = (out[e.material] ?? 0) + e.kg;
    }
    return out;
  }

  bool get isEmpty => entries.isEmpty;

  /// Adds a weigh-in. The oldest entry is dropped once the bag holds
  /// [maxEntries], so the stored list cannot grow without a limit.
  Bag add(String material, double kg, DateTime now) {
    final next = [...entries, BagEntry(material, kg, now)];
    if (next.length > maxEntries) next.removeRange(0, next.length - maxEntries);
    return Bag(next);
  }

  Bag removeAt(int index) {
    if (index < 0 || index >= entries.length) return this;
    final next = [...entries]..removeAt(index);
    return Bag(next);
  }

  Bag clear() => empty;

  List<Map<String, dynamic>> toJson() => [for (final e in entries) e.toJson()];

  static Bag fromJson(List<dynamic> rows) => Bag([
        for (final r in rows) BagEntry.fromJson(r as Map<String, dynamic>),
      ]);
}
