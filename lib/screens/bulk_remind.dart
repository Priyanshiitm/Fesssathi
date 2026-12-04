import 'package:flutter/material.dart';

import '../core/actions.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/store.dart';
import 'pro.dart';

/// Walks through every overdue member, opening WhatsApp for each one in turn.
Future<void> openBulkReminders(BuildContext context) async {
  if (!store.isPro) {
    showProDialog(context, tr('pro_needed'));
    return;
  }
  final list = store.needsAttention().where((m) => store.statusOf(m).state == DueState.overdue).toList();
  if (list.isEmpty) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isDismissible: false,
    builder: (c) => _BulkSheet(list: list),
  );
}

class _BulkSheet extends StatefulWidget {
  final List<Member> list;
  const _BulkSheet({required this.list});

  @override
  State<_BulkSheet> createState() => _BulkSheetState();
}

class _BulkSheetState extends State<_BulkSheet> {
  int _i = 0;
  int _sent = 0;

  void _advance() {
    if (_i >= widget.list.length - 1) {
      _finish();
      return;
    }
    setState(() => _i++);
  }

  void _finish() {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    if (_sent > 0) {
      messenger.showSnackBar(SnackBar(content: Text('${tr('reminders_sent')}: $_sent'), behavior: SnackBarBehavior.floating));
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.list[_i];
    final s = store.statusOf(m);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${_i + 1} ${tr('of')} ${widget.list.length}', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (_i + 1) / widget.list.length),
        const SizedBox(height: 16),
        Text(m.name, style: Theme.of(context).textTheme.titleLarge),
        Text('${rs(s.outstanding)} · ${tr('days_overdue', {'n': s.days})}'),
        if (m.phone.isEmpty) Text(tr('no_phone'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F8F4E), minimumSize: const Size.fromHeight(52)),
          onPressed: m.phone.isEmpty
              ? null
              : () async {
                  await sendReminder(context, m);
                  _sent++;
                  if (mounted) _advance();
                },
          icon: const Icon(Icons.chat_outlined),
          label: Text(tr('send')),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: _advance, child: Text(tr('skip')))),
          const SizedBox(width: 8),
          Expanded(
              child: OutlinedButton(
                  onPressed: _finish,
                  child: Text(tr('done')))),
        ]),
      ]),
    );
  }
}
