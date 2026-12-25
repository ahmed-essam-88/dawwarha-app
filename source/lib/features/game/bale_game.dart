import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/progress.dart';
import '../../services/progress_store.dart';

/// اكبس البالة: a block of material drops into one of four bays. Three of the
/// same material in one bay press into a bale; three different materials in one
/// bay ruin it. The point is why mixing destroys value, not which bin is which.
class BaleGame extends StatefulWidget {
  final ProgressStore? progress;
  final int seed;
  const BaleGame({super.key, this.progress, this.seed = 11});
  @override
  State<BaleGame> createState() => _BaleGameState();
}

const _materials = ['plastic', 'paper', 'metal', 'glass'];
const _targetBales = 6;

class _BaleGameState extends State<BaleGame> {
  final List<List<String>> _bays = [[], [], [], []];
  String _next = 'plastic';
  int _bales = 0, _ruined = 0;
  bool _recorded = false;

  @override
  void initState() {
    super.initState();
    _next = _pickNext();
  }

  late final Random _random = Random(widget.seed);

  /// Half the time the next block matches a bay that already has blocks, so a
  /// bale is reachable; the rest of the time it is random, so mixing stays a
  /// real risk the player has to watch for.
  String _pickNext() {
    final partial = _bays.where((b) => b.isNotEmpty && b.length < 3).toList();
    if (partial.isNotEmpty && _random.nextBool()) return partial[_random.nextInt(partial.length)].first;
    return _materials[_random.nextInt(_materials.length)];
  }

  void _drop(int bay) {
    if (_bales >= _targetBales || _ruined >= 3) return;
    final blocks = _bays[bay];
    if (blocks.length >= 3) return;
    setState(() {
      blocks.add(_next);
      if (blocks.length == 3) {
        if (blocks.every((b) => b == blocks.first)) {
          _bales++;
        } else {
          _ruined++;
        }
        _bays[bay] = [];
      }
      _next = _pickNext();
    });
    if (_bales >= _targetBales && !_recorded) {
      _recorded = true;
      widget.progress?.record(ProgressAction.gameWin, perfect: _ruined == 0);
    }
  }

  void _restart() {
    setState(() {
      for (final b in _bays) {
        b.clear();
      }
      _bales = 0;
      _ruined = 0;
      _recorded = false;
      _next = _pickNext();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final over = _bales >= _targetBales || _ruined >= 3;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('bale'))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text(s.t('baleIntro'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            Text('${s.t('balePressed')}: $_bales', key: const Key('bale_score')),
            Text('${s.t('ruined')}: $_ruined', key: const Key('bale_ruined'), style: const TextStyle(color: Colors.redAccent)),
          ]),
          const SizedBox(height: 16),
          if (!over) ...[
            Text(s.t('nextBlock'), style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
            const SizedBox(height: 6),
            Container(
              key: const Key('bale_next'),
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
              child: Text(s.t(_next), style: const TextStyle(color: Colors.white, fontSize: 11)),
            ),
          ],
          const SizedBox(height: 20),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _bays.length; i++)
                  Expanded(
                    child: GestureDetector(
                      key: Key('bale_bay_$i'),
                      onTap: () => _drop(i),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(border: Border.all(color: AppColors.secondary), borderRadius: BorderRadius.circular(8)),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            for (final b in _bays[i])
                              Container(
                                height: 34,
                                margin: const EdgeInsets.only(bottom: 4),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: AppColors.secondary.withOpacity(0.5), borderRadius: BorderRadius.circular(4)),
                                child: Text(s.t(b), style: const TextStyle(fontSize: 9)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (over)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(key: const Key('bale_done'), children: [
                Text(_bales >= _targetBales ? s.t('levelPassed') : s.t('levelFailed'), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                FilledButton(key: const Key('bale_again'), onPressed: _restart, child: Text(s.t('again'))),
              ]),
            ),
        ]),
      ),
    );
  }
}
