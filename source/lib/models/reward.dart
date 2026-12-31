class Reward {
  final String id;
  final String partnerAr;
  final String partnerEn;
  final String titleAr;
  final String titleEn;
  final String detailAr;
  final String detailEn;
  final int cost;
  final String icon;
  final bool active;

  const Reward({
    required this.id,
    required this.partnerAr,
    required this.partnerEn,
    required this.titleAr,
    required this.titleEn,
    this.detailAr = '',
    this.detailEn = '',
    required this.cost,
    this.icon = 'gift',
    this.active = true,
  });

  factory Reward.fromJson(Map<String, dynamic> j) => Reward(
        id: '${j['id']}',
        partnerAr: '${j['partner_ar'] ?? ''}',
        partnerEn: '${j['partner_en'] ?? j['partner_ar'] ?? ''}',
        titleAr: '${j['title_ar'] ?? ''}',
        titleEn: '${j['title_en'] ?? j['title_ar'] ?? ''}',
        detailAr: '${j['detail_ar'] ?? ''}',
        detailEn: '${j['detail_en'] ?? j['detail_ar'] ?? ''}',
        cost: (j['cost'] as num?)?.toInt() ?? 0,
        icon: '${j['icon'] ?? 'gift'}',
        active: j['active'] is bool ? j['active'] as bool : true,
      );
}

class RewardCatalogue {
  final List<Reward> rewards;
  final String noteAr;
  final String noteEn;

  const RewardCatalogue({required this.rewards, this.noteAr = '', this.noteEn = ''});

  List<Reward> get available => rewards.where((r) => r.active && r.cost > 0).toList()..sort((a, b) => a.cost.compareTo(b.cost));

  Reward? byId(String id) {
    for (final r in rewards) {
      if (r.id == id) return r;
    }
    return null;
  }

  static const empty = RewardCatalogue(rewards: []);

  factory RewardCatalogue.fromJson(Map<String, dynamic> j) {
    final raw = j['rewards'];
    final list = <Reward>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final r = Reward.fromJson(item.map((k, v) => MapEntry('$k', v)));
          if (r.id.isNotEmpty && r.titleAr.isNotEmpty) list.add(r);
        }
      }
    }
    return RewardCatalogue(
      rewards: list,
      noteAr: '${j['note_ar'] ?? ''}',
      noteEn: '${j['note_en'] ?? j['note_ar'] ?? ''}',
    );
  }
}

class Voucher {
  final String code;
  final String rewardId;
  final String partnerAr;
  final String partnerEn;
  final String titleAr;
  final String titleEn;
  final int cost;
  final String createdAt;
  bool used;

  Voucher({
    required this.code,
    required this.rewardId,
    required this.partnerAr,
    required this.partnerEn,
    required this.titleAr,
    required this.titleEn,
    required this.cost,
    required this.createdAt,
    this.used = false,
  });

  String partner(bool ar) => ar ? partnerAr : partnerEn;
  String title(bool ar) => ar ? titleAr : titleEn;

  Map<String, dynamic> toJson() => {
        'code': code,
        'rewardId': rewardId,
        'partnerAr': partnerAr,
        'partnerEn': partnerEn,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'cost': cost,
        'createdAt': createdAt,
        'used': used,
      };

  factory Voucher.fromJson(Map<String, dynamic> j) => Voucher(
        code: '${j['code']}',
        rewardId: '${j['rewardId'] ?? ''}',
        partnerAr: '${j['partnerAr'] ?? ''}',
        partnerEn: '${j['partnerEn'] ?? ''}',
        titleAr: '${j['titleAr'] ?? ''}',
        titleEn: '${j['titleEn'] ?? ''}',
        cost: (j['cost'] as num?)?.toInt() ?? 0,
        createdAt: '${j['createdAt'] ?? ''}',
        used: j['used'] == true,
      );

  static String makeCode(DateTime now, int randomPart) {
    const alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
    var v = randomPart.abs();
    final out = StringBuffer();
    for (var i = 0; i < 8; i++) {
      if (i == 4) out.write('-');
      out.write(alphabet[v % alphabet.length]);
      v ~/= alphabet.length;
    }
    final stamp = (now.millisecondsSinceEpoch ~/ 1000) % 46656;
    final tail = StringBuffer();
    var t = stamp;
    for (var i = 0; i < 3; i++) {
      tail.write(alphabet[t % alphabet.length]);
      t ~/= alphabet.length;
    }
    return 'DW-${tail.toString()}-${out.toString()}';
  }
}
