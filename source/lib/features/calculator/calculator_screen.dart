import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/waste_price.dart';
import '../../models/worth.dart';
import '../../providers/locale_provider.dart';
import '../../repositories/prices_repository.dart';
import '../../services/progress_store.dart';
import 'package:provider/provider.dart';

/// Turns the reference price list into "what I have is worth X to Y".
/// Rows whose source does not price per kg are named under the total instead of
/// being guessed at, and the answer is always a range.
class CalculatorScreen extends StatefulWidget {
  final PricesRepository? repository;
  final ProgressStore? progress;
  const CalculatorScreen({super.key, this.repository, this.progress});
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final Future<List<WastePrice>> _future = (widget.repository ?? AssetPricesRepository()).fetch();
  final _controllers = <String, TextEditingController>{};
  WorthTotal? _total;
  bool _empty = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String key) => _controllers.putIfAbsent(key, TextEditingController.new);

  double _kg(String key) => double.tryParse(_controllerFor(key).text.trim().replaceAll(',', '.')) ?? 0;

  void _calculate(List<WastePrice> prices) {
    final lines = [for (final p in prices) WorthLine(p, _kg('${p.material}|${p.itemEn}'))];
    final total = WorthTotal.compute(lines);
    setState(() {
      _total = total;
      _empty = !total.hasValue && total.excluded.isEmpty;
    });
    if (total.hasValue) widget.progress?.recordMoneyCalculatorUse();
  }

  void _clear() {
    for (final c in _controllers.values) {
      c.clear();
    }
    setState(() {
      _total = null;
      _empty = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ar = context.watch<LocaleProvider>().isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('calcTitle'))),
      body: FutureBuilder<List<WastePrice>>(
        future: _future,
        builder: (c, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (snap.hasError || snap.data == null) {
            return Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(s.t('pricesError'), textAlign: TextAlign.center)));
          }
          final prices = snap.data!;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text(s.t('calcIntro'), style: const TextStyle(fontSize: 13, color: AppColors.textGray)),
            const SizedBox(height: 12),
            for (final p in prices) _row(p, ar, s),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: FilledButton(key: const Key('calc_go'), onPressed: () => _calculate(prices), child: Text(s.t('calcButton'))),
              ),
              const SizedBox(width: 8),
              TextButton(key: const Key('calc_clear'), onPressed: _clear, child: Text(s.t('calcClear'))),
            ]),
            if (_empty)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text(s.t('calcNothing'), key: const Key('calc_nothing'))),
            if (_total != null && _total!.hasValue) _result(_total!, s, ar),
            const SizedBox(height: 16),
            Text(s.t('calcSaved'), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          ]);
        },
      ),
    );
  }

  Widget _row(WastePrice p, bool ar, S s) {
    final key = '${p.material}|${p.itemEn}';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ar ? p.itemAr : p.itemEn, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  p.unitUnspecified ? '${p.rangeText} ${p.currency} (${s.t('calcNoUnit')})' : '${p.rangeText} ${p.currency} / ${s.t('calcKg')}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textGray),
                ),
              ),
            ]),
          ),
          SizedBox(
            width: 84,
            child: TextField(
              key: Key('calc_kg_$key'),
              controller: _controllerFor(key),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              textAlign: TextAlign.center,
              decoration: InputDecoration(isDense: true, hintText: s.t('calcKg'), border: const OutlineInputBorder()),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _result(WorthTotal t, S s, bool ar) {
    final date = t.latest == null ? '' : t.latest!.toIso8601String().substring(0, 10);
    return Card(
      key: const Key('calc_result'),
      color: AppColors.secondary.withValues(alpha: 0.25),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              s.t('calcResult').replaceFirst('{min}', fmtAmount(t.min)).replaceFirst('{max}', fmtAmount(t.max)),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          Text(s.t('calcNote').replaceFirst('{date}', date), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          if (t.excluded.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              s.t('calcExcluded').replaceFirst('{items}', t.excluded.map((p) => ar ? p.itemAr : p.itemEn).join('، ')),
              key: const Key('calc_excluded'),
              style: const TextStyle(fontSize: 12, color: AppColors.textGray),
            ),
          ],
        ]),
      ),
    );
  }
}
