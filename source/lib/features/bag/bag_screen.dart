import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/bag.dart';
import '../../models/worth.dart';
import '../../providers/locale_provider.dart';
import '../../services/bag_store.dart';

/// «الكيس بتاعي»: what the user has ready, material by material, so the bag is
/// weighed before a pickup instead of guessed at.
class BagScreen extends StatefulWidget {
  final BagStore? store;
  const BagScreen({super.key, this.store});
  @override
  State<BagScreen> createState() => _BagScreenState();
}

const _materials = ['plastic', 'paper', 'glass', 'metal', 'organic', 'other'];

class _BagScreenState extends State<BagScreen> {
  final _kg = TextEditingController();
  String _material = 'plastic';
  String? _error;

  @override
  void dispose() {
    _kg.dispose();
    super.dispose();
  }

  Future<void> _add(BagStore store) async {
    final s = S(context.read<LocaleProvider>().isArabic);
    final kg = double.tryParse(_kg.text.trim().replaceAll(',', '.'));
    if (kg == null || kg <= 0) {
      setState(() => _error = s.t('bagBadKg'));
      return;
    }
    setState(() => _error = null);
    await store.add(_material, kg);
    _kg.clear();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ar = context.watch<LocaleProvider>().isArabic;
    final store = widget.store ?? context.watch<BagStore>();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
    final bag = store.bag;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('bagTitle'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.t('bagIntro'), style: const TextStyle(fontSize: 13, color: AppColors.textGray)),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s.t('bagTotal')}: ${fmtAmount(bag.totalKg)} ${s.t('kg')}', key: const Key('bag_total'), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final e in bag.byMaterial.entries)
                  Chip(label: Text('${s.t(e.key)} · ${fmtAmount(e.value)} ${s.t('kg')}')),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          key: const Key('bag_material'),
          initialValue: _material,
          decoration: InputDecoration(labelText: s.t('bagMaterial')),
          items: [for (final m in _materials) DropdownMenuItem(value: m, child: Text(s.t(m)))],
          onChanged: (v) => setState(() => _material = v ?? 'plastic'),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('bag_kg'),
              controller: _kg,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              decoration: InputDecoration(labelText: s.t('bagKg')),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(key: const Key('bag_add'), onPressed: () => _add(store), child: Text(s.t('bagAdd'))),
        ]),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, key: const Key('bag_error'), style: TextStyle(color: Colors.red.shade800))),
        const SizedBox(height: 16),
        if (bag.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(s.t('bagEmpty'), key: const Key('bag_empty'), textAlign: TextAlign.center))
        else ...[
          Text(s.t('bagEntries'), style: Theme.of(context).textTheme.titleMedium),
          for (var i = 0; i < bag.entries.length; i++)
            ListTile(
              key: Key('bag_entry_$i'),
              dense: true,
              title: Text('${s.t(bag.entries[i].material)} · ${fmtAmount(bag.entries[i].kg)} ${s.t('kg')}'),
              subtitle: Text(bag.entries[i].at.toIso8601String().substring(0, 10)),
              trailing: IconButton(
                key: Key('bag_remove_$i'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => store.removeAt(i),
              ),
            ),
          TextButton(
            key: const Key('bag_clear'),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  content: Text(s.t('bagClearConfirm')),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
                    TextButton(key: const Key('bag_clear_yes'), onPressed: () => Navigator.pop(c, true), child: Text(s.t('bagClear'))),
                  ],
                ),
              );
              if (ok == true) await store.clear();
            },
            child: Text(s.t('bagClear')),
          ),
        ],
        const SizedBox(height: 12),
        Text(s.t('bagLocal'), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
        if (ar) const SizedBox.shrink(),
      ]),
    );
      },
    );
  }
}
