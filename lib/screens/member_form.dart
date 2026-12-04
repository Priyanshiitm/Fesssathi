import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/actions.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/store.dart';

class MemberFormScreen extends StatefulWidget {
  final Member? member;
  const MemberFormScreen({super.key, this.member});

  @override
  State<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<MemberFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _phone, _batch, _fee, _notes;
  late DateTime _due;
  int _plan = 1;
  bool _paidNow = true;
  String _mode = 'UPI';

  bool get _editing => widget.member != null;

  @override
  void initState() {
    super.initState();
    final m = widget.member;
    _name = TextEditingController(text: m?.name ?? '');
    _phone = TextEditingController(text: m?.phone ?? '');
    _batch = TextEditingController(text: m?.batch ?? '');
    _fee = TextEditingController(text: m == null ? '' : m.fee.round().toString());
    _notes = TextEditingController(text: m?.notes ?? '');
    _due = m == null ? today() : parseYmd(m.nextCharge);
    _plan = m?.planMonths ?? 1;
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _batch, _fee, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(2020),
      lastDate: DateTime(today().year + 3, 12, 31),
    );
    if (d != null) setState(() => _due = d);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final fee = double.parse(_fee.text.trim());
    if (_editing) {
      store.updateMember(widget.member!,
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          batch: _batch.text.trim(),
          notes: _notes.text.trim(),
          fee: fee,
          planMonths: _plan,
          nextDue: _due);
    } else {
      store.addMember(
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          batch: _batch.text.trim(),
          notes: _notes.text.trim(),
          fee: fee,
          planMonths: _plan,
          firstDue: _due,
          paidNow: _paidNow,
          payMode: _mode);
    }
    toast(context, tr('saved'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final batches = store.batches;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? tr('edit_member') : tr('add_member'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: tr('name'), prefixIcon: const Icon(Icons.person_outline)),
            validator: (v) => (v == null || v.trim().isEmpty) ? tr('required') : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
            decoration: InputDecoration(labelText: tr('phone'), prefixIcon: const Icon(Icons.phone_outlined), prefixText: '+91 '),
            validator: (v) {
              final d = digitsOnly(v ?? '');
              if (d.isEmpty) return null;
              return waNumber(d).isEmpty ? tr('bad_phone') : null;
            },
          ),
          const SizedBox(height: 12),
          Autocomplete<String>(
            initialValue: TextEditingValue(text: _batch.text),
            optionsBuilder: (v) => batches.where((b) => b.toLowerCase().contains(v.text.toLowerCase())),
            onSelected: (v) => _batch.text = v,
            fieldViewBuilder: (context, ctrl, focus, onSubmit) {
              return TextFormField(
                controller: ctrl,
                focusNode: focus,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (v) => _batch.text = v,
                decoration: InputDecoration(labelText: tr('batch'), prefixIcon: const Icon(Icons.groups_outlined)),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _fee,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: tr('fee'), prefixIcon: const Icon(Icons.currency_rupee)),
                validator: (v) => (double.tryParse((v ?? '').trim()) ?? 0) <= 0 ? tr('bad_amount') : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _plan,
                decoration: InputDecoration(labelText: tr('plan')),
                items: [1, 3, 6, 12].map((p) => DropdownMenuItem(value: p, child: Text(planLabel(p)))).toList(),
                onChanged: (v) => setState(() => _plan = v ?? 1),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: InputDecoration(
                  labelText: _editing ? tr('next_due') : tr('first_due'), prefixIcon: const Icon(Icons.event_outlined)),
              child: Text(fmtDate(ymd(_due))),
            ),
          ),
          if (!_editing) ...[
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('paid_now')),
              value: _paidNow,
              onChanged: (v) => setState(() => _paidNow = v),
            ),
            if (_paidNow)
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'UPI', label: Text('UPI')),
                  ButtonSegment(value: 'Cash', label: Text('Cash')),
                  ButtonSegment(value: 'Bank', label: Text('Bank')),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _notes,
            maxLines: 2,
            decoration: InputDecoration(labelText: tr('notes'), prefixIcon: const Icon(Icons.notes)),
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _save,
            child: Text(tr('save')),
          ),
        ]),
      ),
    );
  }
}
