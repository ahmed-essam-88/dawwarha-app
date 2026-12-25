import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/locale_provider.dart';
import 'disposal_data.dart';

/// «أرمي دي فين؟»: a search over the things the scanner cannot classify, so
/// organic waste, oil, batteries and medicine are not left to a guess.
class GuideScreen extends StatefulWidget {
  final List<DisposalItem>? items;
  const GuideScreen({super.key, this.items});
  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ar = context.watch<LocaleProvider>().isArabic;
    final all = widget.items ?? disposalItems;
    final q = _q.trim().toLowerCase();
    final list = q.isEmpty
        ? all
        : all.where((i) => i.ar.contains(q) || i.en.toLowerCase().contains(q) || s.t(i.bin).contains(q)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('guideTitle'))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            key: const Key('guide_search'),
            decoration: InputDecoration(isDense: true, hintText: s.t('guideSearch'), border: const OutlineInputBorder()),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(s.t('guideEmpty'), key: const Key('guide_empty'), textAlign: TextAlign.center)))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (c, i) {
                    final it = list[i];
                    return ListTile(
                      key: Key('guide_item_$i'),
                      title: Text(ar ? it.ar : it.en),
                      subtitle: Text('${s.t('guideBin')}: ${s.t(it.bin)}\n${ar ? it.noteAr : it.noteEn}', style: const TextStyle(fontSize: 12)),
                      isThreeLine: true,
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(s.t('guideNote'), style: const TextStyle(fontSize: 11, color: AppColors.textGray), textAlign: TextAlign.center),
        ),
      ]),
    );
  }
}
