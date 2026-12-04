import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'bulk_remind.dart';
import 'member_form.dart';
import 'pro.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onOpenMembers;
  const DashboardScreen({super.key, required this.onOpenMembers});

  void _add(BuildContext context) {
    if (!store.canAddMember) {
      showProDialog(context, tr('limit_hit', {'n': kFreeLimit}));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => const MemberFormScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final s = store.monthStats();
        final attention = store.needsAttention();
        final t = today();
        return Scaffold(
          floatingActionButton: store.members.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _add(context),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(tr('add_member')),
                ),
          body: CustomScrollView(slivers: [
            SliverToBoxAdapter(child: _Cover(stats: s, monthLabel: monthName(t))),
            if (store.members.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: Center(child: EmptyState(onAdd: () => _add(context))))
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Row(children: [
                    _Tile(label: tr('overdue'), value: '${s.overdue}', color: statusColor(context, DueState.overdue)),
                    _Tile(label: tr('due_soon'), value: '${s.dueSoon}', color: statusColor(context, DueState.soon)),
                    _Tile(label: tr('active'), value: '${s.active}', color: statusColor(context, DueState.clear)),
                  ]),
                ),
              ),
              if (s.overdue > 0)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1F8F4E), minimumSize: const Size.fromHeight(48)),
                      onPressed: () => openBulkReminders(context),
                      icon: const Icon(Icons.campaign_outlined),
                      label: Text('${tr('remind_all')} (${s.overdue})'),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: SectionTitle(tr('needs_attention'),
                    trailing: TextButton(onPressed: onOpenMembers, child: Text(tr('f_all')))),
              ),
              if (attention.isEmpty)
                SliverToBoxAdapter(
                    child: Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: Text(tr('all_clear'))))
              else
                SliverList.builder(
                  itemCount: attention.length > 15 ? 15 : attention.length,
                  itemBuilder: (c, i) => MemberTile(attention[i]),
                ),
              SliverToBoxAdapter(child: SectionTitle(tr('last_6'))),
              const SliverToBoxAdapter(child: _TrendChart()),
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ]),
        );
      },
    );
  }
}

class _Cover extends StatelessWidget {
  final MonthStats stats;
  final String monthLabel;
  const _Cover({required this.stats, required this.monthLabel});

  @override
  Widget build(BuildContext context) {
    const light = Color(0xFFFFF6EE);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [kRed, kRedDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border(bottom: BorderSide(color: kGold, width: 5)),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(store.biz.name.isEmpty ? 'FeeSaathi' : store.biz.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: light, fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          if (store.isPro)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(99)),
              child: const Text('PRO', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: Colors.black)),
            ),
        ]),
        Text(monthLabel, style: TextStyle(color: light.withValues(alpha: 0.8))),
        const SizedBox(height: 14),
        Text(tr('collected_month'), style: TextStyle(color: light.withValues(alpha: 0.85), fontSize: 13)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(rs(stats.collected),
              style: const TextStyle(color: light, fontSize: 38, fontWeight: FontWeight.w800, height: 1.1)),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: stats.progress,
            minHeight: 10,
            backgroundColor: Colors.black.withValues(alpha: 0.25),
            color: kGold,
          ),
        ),
        const SizedBox(height: 8),
        Text('${tr('to_collect')}: ${rs(stats.pending)}  ·  ${(stats.progress * 100).round()}%',
            style: const TextStyle(color: light, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Tile({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
            Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart();

  @override
  Widget build(BuildContext context) {
    final data = store.monthlyTrend(6);
    final maxV = data.fold<double>(0, (a, e) => e.value > a ? e.value : a);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: SizedBox(
        height: 170,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: data.asMap().entries.map((en) {
            final e = en.value;
            final last = en.key == data.length - 1;
            final h = maxV <= 0 ? 0.0 : (e.value / maxV) * 110;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(e.value <= 0 ? '—' : rs(e.value),
                        style: TextStyle(fontSize: 11, fontWeight: last ? FontWeight.w800 : FontWeight.w500)),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: h < 3 ? 3 : h,
                    decoration: BoxDecoration(
                      color: last ? kRed : scheme.primary.withValues(alpha: 0.35),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(monthShort(e.key), style: const TextStyle(fontSize: 12)),
                ]),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
