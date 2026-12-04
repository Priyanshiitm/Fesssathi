import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../widgets/common.dart';
import 'member_form.dart';
import 'pro.dart';

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  String _q = '';
  String _filter = 'all';
  String _batch = '';

  bool _match(Member m) {
    final s = store.statusOf(m).state;
    switch (_filter) {
      case 'overdue':
        if (s != DueState.overdue) return false;
        break;
      case 'soon':
        if (s != DueState.soon) return false;
        break;
      case 'paid':
        if (s != DueState.clear) return false;
        break;
      case 'left':
        if (s != DueState.inactive) return false;
        break;
      default:
        if (s == DueState.inactive) return false;
    }
    if (_batch.isNotEmpty && m.batch.trim() != _batch) return false;
    if (_q.isEmpty) return true;
    final hay = '${m.name} ${m.phone} ${m.batch}'.toLowerCase();
    return hay.contains(_q.toLowerCase());
  }

  void _add() {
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
        final list = store.sortedMembers().where(_match).toList();
        final batches = store.batches;
        if (_batch.isNotEmpty && !batches.contains(_batch)) _batch = '';
        final filters = {
          'all': tr('f_all'),
          'overdue': tr('f_overdue'),
          'soon': tr('f_soon'),
          'paid': tr('f_paid'),
          'left': tr('f_inactive'),
        };
        return Scaffold(
          appBar: AppBar(
            title: Text('${tr('members')} (${store.activeCount})'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(116),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: tr('search'),
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _q = v.trim()),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      ...filters.entries.map((e) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(e.value),
                              selected: _filter == e.key,
                              onSelected: (_) => setState(() => _filter = e.key),
                            ),
                          )),
                      if (batches.length > 1)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: DropdownButton<String>(
                            value: _batch,
                            underline: const SizedBox(),
                            items: [
                              DropdownMenuItem(value: '', child: Text(tr('batch'))),
                              ...batches.map((b) => DropdownMenuItem(value: b, child: Text(b))),
                            ],
                            onChanged: (v) => setState(() => _batch = v ?? ''),
                          ),
                        ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _add,
            icon: const Icon(Icons.person_add_alt_1),
            label: Text(tr('add_member')),
          ),
          body: store.members.isEmpty
              ? Center(child: SingleChildScrollView(child: EmptyState(onAdd: _add)))
              : list.isEmpty
                  ? Center(child: Text(tr('no_match')))
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                      itemBuilder: (c, i) => MemberTile(list[i]),
                    ),
        );
      },
    );
  }
}
