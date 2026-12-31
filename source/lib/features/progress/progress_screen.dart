import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/progress.dart';
import '../../providers/locale_provider.dart';
import '../../services/progress_store.dart';
import '../rewards/rewards_screen.dart';

/// Points, level, streak and badges. Everything here is local to the phone.
class ProgressScreen extends StatelessWidget {
  final ProgressStore? store;
  const ProgressScreen({super.key, this.store});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ar = context.watch<LocaleProvider>().isArabic;
    final progress = store ?? context.watch<ProgressStore>();
    final st = progress.state;
    final next = st.nextLevel;
    final ratio = next == null ? 1.0 : (st.pointsIntoLevel / (next.at - st.level.at)).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: Text(s.t('progressTitle'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.workspace_premium, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(ar ? st.level.ar : st.level.en, key: const Key('prog_level'), style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Text('${st.points} ${s.t('points')}', key: const Key('prog_points'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 10),
              ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: ratio, minHeight: 10)),
              const SizedBox(height: 6),
              Text(
                next == null ? s.t('maxLevel') : s.t('nextLevel').replaceFirst('{n}', '${st.pointsToNextLevel}'),
                style: const TextStyle(fontSize: 12, color: AppColors.textGray),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.local_fire_department, color: AppColors.primary),
            title: Text('${st.streak} ${s.t('streakDays')}', key: const Key('prog_streak')),
            subtitle: Text('${s.t('freezes')}: ${st.freezes}\n${s.t('freezeExplain')}'),
            isThreeLine: true,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('progress_open_rewards'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RewardsScreen())),
          icon: const Icon(Icons.card_giftcard),
          label: Text('${s.t('rewardsOpen')} · ${st.points} ${s.t('points')}'),
        ),
        const SizedBox(height: 16),
        Text(s.t('badges'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final b in progressBadges)
            Chip(
              key: Key('badge_${b.id}'),
              avatar: Icon(st.badges.contains(b.id) ? Icons.military_tech : Icons.lock_outline,
                  size: 18, color: st.badges.contains(b.id) ? AppColors.primary : AppColors.textGray),
              label: Text(
                st.badges.contains(b.id) ? (ar ? b.ar : b.en) : '${ar ? b.ar : b.en} · ${s.t('badgeLocked')}',
                style: TextStyle(color: st.badges.contains(b.id) ? AppColors.textDark : AppColors.textGray),
              ),
            ),
        ]),
        const SizedBox(height: 20),
        Text(s.t('economy'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final e in _economy(ar)) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $e', style: const TextStyle(fontSize: 13))),
        const SizedBox(height: 8),
        Text(s.t('economyNote'), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
        const SizedBox(height: 12),
        Text(s.t('progressLocal'), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
      ]),
    );
  }

  List<String> _economy(bool ar) {
    String label(ProgressAction a) => switch (a) {
          ProgressAction.scanConfirmed => ar ? 'عملية مسح مؤكدة' : 'a confirmed scan',
          ProgressAction.correction => ar ? 'تصحيح نتيجة الماسح' : 'correcting the scanner',
          ProgressAction.lesson => ar ? 'درس تعليمي (مرة واحدة لكل درس)' : 'a lesson (once each)',
          ProgressAction.gameWin => ar ? 'فوز بلعبة' : 'winning a game',
          ProgressAction.gameReplay => ar ? 'إعادة مستوى خلصته' : 'replaying a won level',
          ProgressAction.dailyChallenge => ar ? 'تحدي اليوم' : "today's challenge",
          ProgressAction.pickupSent => ar ? 'طلب استلام اتبعت' : 'a pickup request sent',
          ProgressAction.pickupDone => ar ? 'طلب استلام اتعلّم «تم»' : 'marking a pickup done',
          ProgressAction.centreReport => ar ? 'بلاغ أو اقتراح مكان' : 'reporting or suggesting a place',
        };
    final out = <String>[];
    actionRules.forEach((a, r) {
      final cap = r.perDay != null
          ? (ar ? '${r.perDay} في اليوم' : '${r.perDay} a day')
          : r.perWeek != null
              ? (ar ? '${r.perWeek} في الأسبوع' : '${r.perWeek} a week')
              : '';
      out.add('${r.points} ${ar ? 'نقطة' : 'points'} · ${label(a)}${cap.isEmpty ? '' : ' · $cap'}');
    });
    return out;
  }
}
