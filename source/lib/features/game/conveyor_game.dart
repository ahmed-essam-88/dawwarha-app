import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/progress.dart';
import '../../services/progress_store.dart';
import 'game_data.dart';
import 'item_picture.dart';

/// خط الفرز: items come down a belt one at a time and you have to hit the right
/// bin gate before the item falls off. Food containers have to go through the
/// wash station first, or they spoil the bale, which is the part of sorting the
/// other games never taught.
class ConveyorGame extends StatefulWidget {
  final ProgressStore? progress;
  final List<GameItem>? items;
  final Duration perItem;
  const ConveyorGame({super.key, this.progress, this.items, this.perItem = const Duration(seconds: 9)});
  @override
  State<ConveyorGame> createState() => _ConveyorGameState();
}

const _bins = ['plastic', 'metal', 'glass', 'paper', 'organic'];
const _containerWords = ['bottle', 'can', 'jar', 'box'];

class _ConveyorGameState extends State<ConveyorGame> {
  late final List<GameItem> _items = widget.items ?? ([...gameLevels[0], ...gameLevels[1]].take(10).toList());
  int _i = 0, _right = 0, _lives = 3;
  bool _washed = false, _done = false, _recorded = false;
  double _left = 1;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _left = 1;
    const step = Duration(milliseconds: 100);
    _timer = Timer.periodic(step, (t) {
      if (!mounted) return;
      setState(() => _left -= step.inMilliseconds / widget.perItem.inMilliseconds);
      if (_left <= 0) _next(wrong: true);
    });
  }

  bool get _needsWash => _containerWords.any((w) => _items[_i].en.toLowerCase().contains(w));

  void _next({required bool wrong}) {
    if (_done) return;
    _timer?.cancel();
    setState(() {
      if (wrong) _lives--;
      _i++;
      _washed = false;
      if (_lives <= 0 || _i >= _items.length) _done = true;
    });
    if (_done) {
      _finish();
    } else {
      _startTimer();
    }
  }

  void _finish() {
    if (_recorded) return;
    _recorded = true;
    if (_right >= (_items.length * 0.8).ceil()) {
      widget.progress?.record(ProgressAction.gameWin, perfect: _lives == 3);
    }
  }

  void _pick(String bin) {
    if (_done) return;
    final item = _items[_i];
    if (item.answer == bin && (!_needsWash || _washed)) {
      setState(() => _right++);
      _next(wrong: false);
    } else {
      _next(wrong: true);
    }
  }

  void _wash() {
    if (_done || _washed) return;
    setState(() => _washed = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (_done) {
      final won = _right >= (_items.length * 0.8).ceil();
      return Scaffold(
        appBar: AppBar(title: Text(s.t('conveyor'))),
        body: Center(
          key: const Key('conv_done'),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(won ? Icons.verified : Icons.refresh, size: 56, color: AppColors.primary),
              const SizedBox(height: 12),
              Text('${s.t(won ? 'levelPassed' : 'levelFailed')} · $_right / ${_items.length}', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('conv_again'),
                onPressed: () => setState(() {
                  _i = 0;
                  _right = 0;
                  _lives = 3;
                  _washed = false;
                  _done = false;
                  _recorded = false;
                  _startTimer();
                }),
                child: Text(s.t('again')),
              ),
            ]),
          ),
        ),
      );
    }
    final item = _items[_i];
    return Scaffold(
      appBar: AppBar(title: Text(s.t('conveyor'))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Text('${s.t('right')}: $_right', key: const Key('conv_score')),
            const Spacer(),
            for (var i = 0; i < _lives; i++)
              const Padding(padding: EdgeInsets.only(left: 2), child: Icon(Icons.favorite, size: 18, color: Colors.redAccent)),
          ]),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: _left.clamp(0, 1), minHeight: 8)),
          const Spacer(),
          ItemPicture(item.pic, size: 96),
          const SizedBox(height: 8),
          Text(item.ar, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(s.t('convIntro'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.textGray)),
          if (_needsWash)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const Key('conv_wash'),
                onPressed: _washed ? null : _wash,
                icon: Icon(_washed ? Icons.check : Icons.wash, size: 18),
                label: Text(s.t('washIt')),
              ),
            ),
          const Spacer(),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
            for (final b in _bins)
              FilledButton(
                key: Key('conv_bin_$b'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () => _pick(b),
                child: Text(s.t(b)),
              ),
          ]),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}
