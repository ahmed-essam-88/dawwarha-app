import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/pickup_ticket.dart';
import '../../models/progress.dart';
import '../../models/worth.dart';
import '../../providers/locale_provider.dart';
import '../../services/pickup_history.dart';
import '../../services/progress_store.dart';

/// The pickup requests the user sent, with a status he sets himself. There is
/// no server behind this, and the screen says so.
class PickupHistoryScreen extends StatelessWidget {
  final PickupHistory? history;
  final ProgressStore? progress;
  const PickupHistoryScreen({super.key, this.history, this.progress});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ar = context.watch<LocaleProvider>().isArabic;
    final h = history ?? context.watch<PickupHistory>();
    final p = progress ?? context.watch<ProgressStore>();
    return ListenableBuilder(
      listenable: h,
      builder: (context, _) {
    final tickets = h.tickets;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('historyTitle'))),
      body: tickets.isEmpty
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(s.t('historyEmpty'), key: const Key('history_empty'), textAlign: TextAlign.center)))
          : ListView(padding: const EdgeInsets.all(12), children: [
              for (final t in tickets)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    key: Key('ticket_${t.id}'),
                    title: Text('${s.t(t.material)} · ${fmtAmount(t.kg)} ${s.t('kg')} · ${t.items}'),
                    subtitle: Text('${t.at.toIso8601String().substring(0, 10)}\n${s.t('historyStatus')}: ${s.t('status_${t.status.name}')}'),
                    isThreeLine: true,
                    trailing: PopupMenuButton<TicketStatus>(
                      key: Key('ticket_menu_${t.id}'),
                      icon: const Icon(Icons.flag_outlined),
                      onSelected: (v) async {
                        await h.setStatus(t.id, v);
                        if (v == TicketStatus.done) await p.record(ProgressAction.pickupDone);
                      },
                      itemBuilder: (c) => [
                        for (final st in TicketStatus.values)
                          PopupMenuItem(value: st, child: Text(s.t('status_${st.name}'))),
                        PopupMenuItem(value: TicketStatus.sent, child: Text(s.t('historyRemove'), style: TextStyle(color: Colors.red.shade800))),
                      ],
                    ),
                  ),
                ),
              Padding(padding: const EdgeInsets.all(12), child: Text(s.t('historyNote'), style: const TextStyle(fontSize: 11, color: AppColors.textGray), textAlign: TextAlign.center)),
            ]),
    );
      },
    );
  }
}
