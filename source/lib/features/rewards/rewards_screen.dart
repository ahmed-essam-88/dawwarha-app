import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/reward.dart';
import '../../providers/locale_provider.dart';
import '../../services/progress_store.dart';
import '../../services/rewards_store.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  static IconData iconFor(String name) => switch (name) {
        'certificate' => Icons.workspace_premium,
        'star' => Icons.star,
        'percent' => Icons.percent,
        'truck' => Icons.local_shipping,
        'leaf' => Icons.eco,
        _ => Icons.card_giftcard,
      };

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ar = context.watch<LocaleProvider>().isArabic;
    final progress = context.watch<ProgressStore>();
    final store = context.watch<RewardsStore>();
    final state = progress.state;
    final rewards = store.catalogue.available;
    final note = ar ? store.catalogue.noteAr : store.catalogue.noteEn;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('rewardsTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.stars, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text('${state.points} ${s.t('points')}',
                        key: const Key('rewards_balance'), style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    Text(ar ? state.level.ar : state.level.en, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 8),
                  Text(s.t('rewardsNotCash'), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
                  if (state.spent > 0) ...[
                    const SizedBox(height: 4),
                    Text('${s.t('rewardsSpent')}: ${state.spent}', style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(s.t('rewardsTitle'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (rewards.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(s.t('rewardsEmpty'), key: const Key('rewards_empty')),
              ),
            ),
          for (final r in rewards)
            Card(
              key: Key('reward_${r.id}'),
              child: ListTile(
                leading: Icon(iconFor(r.icon), color: AppColors.primary),
                title: Text(ar ? r.titleAr : r.titleEn),
                subtitle: Text(
                  '${ar ? r.partnerAr : r.partnerEn}\n${ar ? r.detailAr : r.detailEn}',
                  style: const TextStyle(fontSize: 12),
                ),
                isThreeLine: true,
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${r.cost}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(s.t('points'), style: const TextStyle(fontSize: 11, color: AppColors.textGray)),
                  ],
                ),
                onTap: () => _confirm(context, s, ar, r, store, progress, state.points),
              ),
            ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(note, style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          ],
          const SizedBox(height: 20),
          Text(s.t('rewardsHistory'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (store.vouchers.isEmpty)
            Text(s.t('rewardsNoHistory'), key: const Key('rewards_no_history'), style: const TextStyle(fontSize: 13))
          else
            for (final v in store.vouchers.reversed)
              Card(
                key: Key('voucher_${v.code}'),
                child: ListTile(
                  leading: Icon(v.used ? Icons.check_circle : Icons.confirmation_number,
                      color: v.used ? AppColors.textGray : AppColors.primary),
                  title: Text(v.title(ar)),
                  subtitle: Text('${v.partner(ar)} · ${v.cost} ${s.t('points')} · ${_date(v.createdAt)}\n${v.code}',
                      style: const TextStyle(fontSize: 12)),
                  isThreeLine: true,
                  trailing: v.used
                      ? Text(s.t('rewardsUsed'), style: const TextStyle(fontSize: 11, color: AppColors.textGray))
                      : TextButton(
                          onPressed: () => store.markUsed(v.code),
                          child: Text(s.t('rewardsMarkUsed')),
                        ),
                  onTap: () => _showVoucher(context, s, ar, v),
                ),
              ),
        ],
      ),
    );
  }

  static String _date(String iso) {
    final t = DateTime.tryParse(iso);
    if (t == null) return iso;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
  }

  Future<void> _confirm(BuildContext context, S s, bool ar, Reward r, RewardsStore store,
      ProgressStore progress, int balance) async {
    if (balance < r.cost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('rewardsLocked').replaceFirst('{n}', '${r.cost - balance}'))),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.t('rewardsConfirmTitle')),
        content: Text('${ar ? r.titleAr : r.titleEn}\n${s.t('rewardsConfirmBody').replaceFirst('{n}', '${r.cost}')}'),
        actions: [
          TextButton(key: const Key('rewards_cancel'), onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
          FilledButton(key: const Key('rewards_confirm'), onPressed: () => Navigator.pop(c, true), child: Text(s.t('rewardsRedeem'))),
        ],
      ),
    );
    if (ok != true) return;
    final voucher = await store.redeem(r, progress);
    if (!context.mounted) return;
    if (voucher == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('rewardsLocked').replaceFirst('{n}', '${r.cost}'))));
      return;
    }
    await _showVoucher(context, s, ar, voucher);
  }

  Future<void> _showVoucher(BuildContext context, S s, bool ar, Voucher v) async {
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.t('rewardsDone')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(v.title(ar), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(v.partner(ar), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
            const SizedBox(height: 12),
            SelectableText(v.code, key: const Key('voucher_code'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
            const SizedBox(height: 8),
            Text(s.t('rewardsCodeHint'), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: v.code));
              if (c.mounted) {
                Navigator.pop(c);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('rewardsCopied'))));
              }
            },
            child: Text(s.t('rewardsCopy')),
          ),
          TextButton(
            onPressed: () => SharePlus.instance.share(ShareParams(
                text: '${v.title(ar)} · ${v.partner(ar)}\n${v.code}\n${s.t('appName')}')),
            child: Text(s.t('rewardsShare')),
          ),
          FilledButton(onPressed: () => Navigator.pop(c), child: Text(s.t('rewardsClose'))),
        ],
      ),
    );
  }
}
