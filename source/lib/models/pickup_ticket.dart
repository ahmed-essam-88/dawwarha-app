/// One pickup request the user sent, with the state they set themselves.
/// The app never talks to a collector, so the status is the user's own note to
/// himself, and the screen says that.
enum TicketStatus { sent, confirmed, done }

class PickupTicket {
  final String id;
  final String material;
  final double kg;
  final int items;
  final DateTime at;
  final TicketStatus status;

  const PickupTicket({
    required this.id,
    required this.material,
    required this.kg,
    required this.items,
    required this.at,
    this.status = TicketStatus.sent,
  });

  PickupTicket withStatus(TicketStatus s) =>
      PickupTicket(id: id, material: material, kg: kg, items: items, at: at, status: s);

  Map<String, dynamic> toJson() => {
        'id': id,
        'material': material,
        'kg': kg,
        'items': items,
        'at': at.toIso8601String(),
        'status': status.name,
      };

  static PickupTicket fromJson(Map<String, dynamic> j) => PickupTicket(
        id: j['id'] as String,
        material: j['material'] as String,
        kg: (j['kg'] as num).toDouble(),
        items: (j['items'] as num).toInt(),
        at: DateTime.parse(j['at'] as String),
        status: TicketStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => TicketStatus.sent),
      );
}
