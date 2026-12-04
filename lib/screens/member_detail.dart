import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/actions.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../widgets/common.dart';
import 'member_form.dart';

class MemberDetailScreen extends StatelessWidget {
  final String memberId;
  const MemberDetailScreen({super.key, required this.memberId});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final m = store.memberById(memberId);
        if (m == null) {
          return Scaffold(appBar: AppBar(), body: Center(child: Text(tr('no_match'))));
        }
        final s = store.statusOf(m);
        final pays = store.paymentsOf(m.id);
        final scheme = Theme.of(context).colorScheme;
        final out = s.outstanding;
        return Scaffold(
          appBar: AppBar(
            title: Text(m.name, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: tr('edit_member'),
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemberFormScreen(member: m))),
              ),
              PopupMenuButton<String>(
                onSelected: (v) => _menu(context, m, v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'active', child: Text(m.active ? tr('mark_left') : tr('mark_active'))),
                  if (out > 0.5) PopupMenuItem(value: 'writeoff', child: Text(tr('write_off'))),
                  PopupMenuItem(value: 'delete', child: Text(tr('delete'))),
                ],
              ),
            ],
          ),
          floatingActionButton: m.active
              ? FloatingActionButton.extended(
                  onPressed: () => showPaymentSheet(context, m),
                  icon: const Icon(Icons.add_card),
                  label: Text(tr('record_payment')),
                )
              : null,
          body: ListView(padding: const EdgeInsets.only(bottom: 100), children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: statusColor(context, s.state).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(out > 0.5 ? tr('owes') : (out < -0.5 ? tr('advance') : tr('settled')),
                    style: TextStyle(color: statusColor(context, s.state), fontWeight: FontWeight.w600)),
                Text(rs(out.abs()),
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: statusColor(context, s.state))),
                const SizedBox(height: 6),
                StatusChip(s, m),
                const SizedBox(height: 10),
                Text('${rs(m.fee)} · ${planLabel(m.planMonths)} · ${tr('next_due')}: ${fmtDate(m.nextCharge)}'),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F8F4E)),
                  onPressed: () => sendReminder(context, m),
                  icon: const Icon(Icons.chat_outlined),
                  label: Text(tr('remind')),
                ),
                OutlinedButton.icon(
                  onPressed: () => callNumber(context, m.phone),
                  icon: const Icon(Icons.call_outlined),
                  label: Text(tr('call')),
                ),
                if (pays.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => sendReceipt(context, pays.first),
                    icon: const Icon(Icons.receipt_outlined),
                    label: Text(tr('receipt')),
                  ),
              ]),
            ),
            ListTile(
              leading: const Icon(Icons.phone_outlined),
              title: Text(m.phone.isEmpty ? '—' : m.phone),
              subtitle: Text(tr('phone')),
            ),
            if (m.batch.isNotEmpty)
              ListTile(leading: const Icon(Icons.groups_outlined), title: Text(m.batch), subtitle: Text(tr('batch'))),
            if (m.notes.isNotEmpty)
              ListTile(leading: const Icon(Icons.notes), title: Text(m.notes), subtitle: Text(tr('notes'))),
            SectionTitle(tr('history')),
            if (pays.isEmpty)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(tr('no_payments')))
            else
              ...pays.map((p) => ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(p.mode == 'Cash' ? Icons.payments_outlined : Icons.qr_code_2, size: 20),
                    ),
                    title: Text(rs(p.amount), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${fmtDate(p.date)} · ${p.mode} · #${p.receiptNo}${p.note.isEmpty ? '' : ' · ${p.note}'}'),
                    trailing: IconButton(
                      tooltip: tr('receipt'),
                      icon: const Icon(Icons.share_outlined),
                      onPressed: () => sendReceipt(context, p),
                    ),
                    onLongPress: () async {
                      if (await confirm(context, '${tr('delete')} ${rs(p.amount)} (${fmtDate(p.date)})?')) {
                        final snap = store.snapshot();
                        store.deletePayment(p);
                        if (context.mounted) {
                          toast(context, tr('saved'), actionLabel: tr('undo'), onAction: () => store.restoreSnapshot(snap));
                        }
                      }
                    },
                  )),
          ]),
        );
      },
    );
  }

  Future<void> _menu(BuildContext context, Member m, String v) async {
    final snap = store.snapshot();
    if (v == 'active') {
      store.setActive(m, !m.active);
      toast(context, tr('saved'), actionLabel: tr('undo'), onAction: () => store.restoreSnapshot(snap));
    } else if (v == 'writeoff') {
      if (await confirm(context, '${tr('write_off')}: ${rs(store.outstanding(m))}?', ok: tr('write_off'))) {
        store.writeOff(m);
        if (context.mounted) {
          toast(context, tr('saved'), actionLabel: tr('undo'), onAction: () => store.restoreSnapshot(snap));
        }
      }
    } else if (v == 'delete') {
      if (await confirm(context, tr('confirm_delete'))) {
        store.deleteMember(m);
        if (context.mounted) {
          toast(context, '${m.name} — ${tr('delete')}', actionLabel: tr('undo'), onAction: () => store.restoreSnapshot(snap));
          Navigator.pop(context);
        }
      }
    }
  }
}

Future<void> showPaymentSheet(BuildContext context, Member m) async {
  final amountCtrl = TextEditingController(text: store.askAmount(m).round().toString());
  final noteCtrl = TextEditingController();
  var mode = 'UPI';
  var date = today();
  final formKey = GlobalKey<FormState>();

  final saved = await showModalBottomSheet<Payment>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(
      builder: (c, setS) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(c).viewInsets.bottom + 16),
        child: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${tr('record_payment')} — ${m.name}', style: Theme.of(c).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextFormField(
              controller: amountCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: tr('amount'), prefixIcon: const Icon(Icons.currency_rupee)),
              validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? tr('bad_amount') : null,
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'UPI', label: Text('UPI')),
                ButtonSegment(value: 'Cash', label: Text('Cash')),
                ButtonSegment(value: 'Bank', label: Text('Bank')),
                ButtonSegment(value: 'Other', label: Text('Other')),
              ],
              selected: {mode},
              onSelectionChanged: (s) => setS(() => mode = s.first),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_outlined),
              label: Text('${tr('date')}: ${fmtDate(ymd(date))}'),
              onPressed: () async {
                final d = await showDatePicker(
                    context: c, initialDate: date, firstDate: DateTime(2020), lastDate: today());
                if (d != null) setS(() => date = d);
              },
            ),
            const SizedBox(height: 12),
            TextField(controller: noteCtrl, decoration: InputDecoration(labelText: tr('note'))),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final p = store.recordPayment(
                    m, double.parse(amountCtrl.text), mode, ymd(date), noteCtrl.text.trim());
                Navigator.pop(c, p);
              },
              child: Text(tr('save')),
            ),
          ]),
        ),
      ),
    ),
  );
  if (saved != null && context.mounted) {
    toast(context, '${tr('payment_saved')} · ${rs(saved.amount)}',
        actionLabel: tr('receipt'), onAction: () => sendReceipt(context, saved));
  }
}
