import 'package:flutter/material.dart';

import '../core/actions.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../screens/member_detail.dart';

String statusText(MemberStatus s, Member m) {
  switch (s.state) {
    case DueState.overdue:
      return s.days == 0 ? tr('due_today') : tr('days_overdue', {'n': s.days});
    case DueState.soon:
      return s.days == 0 ? tr('due_today') : tr('due_in', {'n': s.days});
    case DueState.clear:
      return tr('due_on', {'d': fmtShort(m.nextCharge)});
    case DueState.inactive:
      return tr('left');
  }
}

Color statusColor(BuildContext context, DueState s) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  switch (s) {
    case DueState.overdue:
      return dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E);
    case DueState.soon:
      return dark ? const Color(0xFFFFC85C) : const Color(0xFF8A5A00);
    case DueState.clear:
      return dark ? const Color(0xFF5CC1A6) : kGreen;
    case DueState.inactive:
      return Theme.of(context).colorScheme.outline;
  }
}

class StatusChip extends StatelessWidget {
  final MemberStatus status;
  final Member member;
  const StatusChip(this.status, this.member, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(context, status.state);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
      child: Text(statusText(status, member),
          style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600), maxLines: 1),
    );
  }
}

class MemberTile extends StatelessWidget {
  final Member m;
  const MemberTile(this.m, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = store.statusOf(m);
    final scheme = Theme.of(context).colorScheme;
    final amount = s.state == DueState.overdue ? s.outstanding : m.fee;
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 16, right: 4),
      leading: CircleAvatar(
        backgroundColor: statusColor(context, s.state).withValues(alpha: 0.15),
        foregroundColor: statusColor(context, s.state),
        child: Text(initials(m.name), style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      title: Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(children: [
          Flexible(child: StatusChip(s, m)),
          if (m.batch.isNotEmpty) ...[
            const SizedBox(width: 6),
            Flexible(
                child: Text(m.batch,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.outline, fontSize: 13))),
          ]
        ]),
      ),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(rs(amount),
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: s.state == DueState.overdue ? statusColor(context, s.state) : null)),
        if (m.active && (s.state == DueState.overdue || s.state == DueState.soon))
          IconButton(
            tooltip: tr('remind'),
            icon: const Icon(Icons.chat_outlined, color: Color(0xFF1F8F4E)),
            onPressed: () => sendReminder(context, m),
          )
        else
          const SizedBox(width: 12),
      ]),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemberDetailScreen(memberId: m.id))),
    );
  }
}

class EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const EmptyState({super.key, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.menu_book_rounded, size: 64, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 12),
        Text(tr('empty_title'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(tr('empty_body'), textAlign: TextAlign.center),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.person_add_alt_1), label: Text(tr('add_member'))),
        const SizedBox(height: 8),
        TextButton(onPressed: store.loadSample, child: Text(tr('try_sample'))),
      ]),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 8, 6),
      child: Row(children: [
        Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}
