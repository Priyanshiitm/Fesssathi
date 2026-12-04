import 'package:flutter/material.dart';

import '../core/actions.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/messages.dart';
import '../core/store.dart';
import 'pro.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final t = today();
    _month = DateTime(t.year, t.month, 1);
  }

  void _shift(int d) => setState(() => _month = DateTime(_month.year, _month.month + d, 1));

  Future<void> _export() async {
    if (!store.isPro) {
      showProDialog(context, tr('pro_needed'));
      return;
    }
    await shareFile('feesaathi-payments-${ymd(today())}.csv', store.paymentsCsv(), 'text/csv');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.paymentsInMonth(_month.year, _month.month);
        final total = list.fold<double>(0, (a, p) => a + p.amount);
        final t = today();
        final isCurrent = _month.year == t.year && _month.month == t.month;
        final modes = <String, double>{};
        for (final p in list) {
          modes[p.mode] = (modes[p.mode] ?? 0) + p.amount;
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('payments')),
            actions: [
              IconButton(
                tooltip: tr('share_report'),
                icon: const Icon(Icons.ios_share),
                onPressed: () => shareText(monthReport(_month.year, _month.month)),
              ),
              IconButton(tooltip: tr('export_csv'), icon: const Icon(Icons.table_view_outlined), onPressed: _export),
            ],
          ),
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(children: [
                IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
                Expanded(
                  child: Text(monthName(_month),
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(onPressed: isCurrent ? null : () => _shift(1), icon: const Icon(Icons.chevron_right)),
              ]),
            ),
            Card(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('month_total')),
                  Text(rs(total), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                  if (modes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(modes.entries.map((e) => '${e.key} ${rs(e.value)}').join('  ·  ')),
                    ),
                ]),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? Center(child: Text(tr('no_payments')))
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 16),
                      itemBuilder: (c, i) {
                        final p = list[i];
                        return ListTile(
                          title: Text(p.memberName, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('${fmtDate(p.date)} · ${p.mode} · #${p.receiptNo}'),
                          trailing: Text(rs(p.amount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          onTap: () => sendReceipt(context, p),
                          onLongPress: () async {
                            if (await confirm(context, '${tr('delete')} ${p.memberName} ${rs(p.amount)}?')) {
                              final snap = store.snapshot();
                              store.deletePayment(p);
                              if (context.mounted) {
                                toast(context, tr('saved'),
                                    actionLabel: tr('undo'), onAction: () => store.restoreSnapshot(snap));
                              }
                            }
                          },
                        );
                      },
                    ),
            ),
          ]),
        );
      },
    );
  }
}
