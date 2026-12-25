import 'waste_price.dart';

class WorthLine {
  final WastePrice price;
  final double kg;
  const WorthLine(this.price, this.kg);
}

/// What a set of weighed materials is worth, always as a range.
/// A single number would be a promise the app cannot keep: the buyer weighs
/// and grades the material himself.
class WorthTotal {
  final double min, max;
  final List<WastePrice> used;
  final List<WastePrice> excluded; // rows whose source does not state a per-kg unit
  final DateTime? latest; // newest price date among the rows that were used

  const WorthTotal({required this.min, required this.max, required this.used, required this.excluded, this.latest});

  static const empty = WorthTotal(min: 0, max: 0, used: [], excluded: []);

  bool get hasValue => used.isNotEmpty;

  static WorthTotal compute(List<WorthLine> lines) {
    var min = 0.0, max = 0.0;
    final used = <WastePrice>[], excluded = <WastePrice>[];
    DateTime? latest;
    for (final l in lines) {
      if (l.kg <= 0) continue;
      if (l.price.unitUnspecified) {
        if (!excluded.contains(l.price)) excluded.add(l.price);
        continue;
      }
      min += l.price.minPerKg * l.kg;
      max += l.price.maxPerKg * l.kg;
      used.add(l.price);
      if (latest == null || l.price.updatedAt.isAfter(latest)) latest = l.price.updatedAt;
    }
    return WorthTotal(min: min, max: max, used: used, excluded: excluded, latest: latest);
  }
}

/// 18.5 -> "18.5", 18.0 -> "18", with no thousands separator so the digits
/// read the same in Arabic and English.
String fmtAmount(double v) {
  if ((v - v.roundToDouble()).abs() < 0.005) return v.round().toString();
  return v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}
