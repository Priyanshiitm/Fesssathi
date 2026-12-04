import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/actions.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../widgets/common.dart';
import 'biz_fields.dart';
import 'pro.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _backup(BuildContext context) async {
    await shareFile(
      'feesaathi-backup-${ymd(today())}.json',
      store.snapshot(),
      'application/json',
      text: 'FeeSaathi backup ${fmtDate(ymd(today()))}',
    );
  }

  Future<void> _restore(BuildContext context) async {
    try {
      final f = await FilePicker.pickFile();
      if (f == null) return;
      final bytes = await f.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: true);
      if (!context.mounted) return;
      if (!await confirm(context, '${tr('restore')}?', ok: tr('restore'))) return;
      final ok = store.importBackup(text);
      if (context.mounted) toast(context, ok ? tr('restore_ok') : tr('restore_bad'));
    } catch (_) {
      if (context.mounted) toast(context, tr('restore_bad'));
    }
  }

  Future<void> _exportMembers(BuildContext context) async {
    if (!store.isPro) {
      showProDialog(context, tr('pro_needed'));
      return;
    }
    await shareFile('feesaathi-members-${ymd(today())}.csv', store.membersCsv(), 'text/csv');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final until = store.proUntil;
        return Scaffold(
          appBar: AppBar(title: Text(tr('settings'))),
          body: ListView(children: [
            Card(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: ListTile(
                leading: const Icon(Icons.workspace_premium, color: Color(0xFFF0A81C), size: 32),
                title: Text(tr('pro'), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(store.isPro && until != null
                    ? '${tr('pro_active')} ${fmtDate(ymd(until))}'
                    : '$kPriceMonthly · ${tr('go_pro')}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProScreen())),
              ),
            ),
            SectionTitle(tr('business')),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(store.biz.name.isEmpty ? '—' : store.biz.name),
              subtitle: Text('${tr('t_${store.biz.type}')} · UPI: ${store.biz.upi.isEmpty ? '—' : store.biz.upi}'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BizEditScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(tr('ui_lang')),
              trailing: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'en', label: Text('EN')),
                  ButtonSegment(value: 'hi', label: Text('हिं')),
                ],
                selected: {store.uiLang},
                onSelectionChanged: (s) => store.setUiLang(s.first),
              ),
            ),
            SectionTitle(tr('backup')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(tr('data_note'), style: TextStyle(color: Theme.of(context).colorScheme.outline)),
            ),
            ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: Text(tr('backup')),
              onTap: () => _backup(context),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: Text(tr('restore')),
              onTap: () => _restore(context),
            ),
            ListTile(
              leading: const Icon(Icons.table_view_outlined),
              title: Text(tr('export_csv')),
              subtitle: Text(tr('members')),
              onTap: () => _exportMembers(context),
            ),
            SectionTitle(tr('about')),
            if (kPrivacyUrl.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text(tr('privacy')),
                onTap: () => openLink(kPrivacyUrl),
              ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('FeeSaathi 1.0'),
              subtitle: Text('${tr('shop_id')}: ${store.shopId}'),
            ),
            ListTile(
              leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
              title: Text(tr('clear_all'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () async {
                if (await confirm(context, tr('clear_confirm'))) {
                  final snap = store.snapshot();
                  store.clearAll();
                  if (context.mounted) {
                    toast(context, tr('saved'), actionLabel: tr('undo'), onAction: () => store.restoreSnapshot(snap));
                  }
                }
              },
            ),
            const SizedBox(height: 24),
          ]),
        );
      },
    );
  }
}

class BizEditScreen extends StatefulWidget {
  const BizEditScreen({super.key});

  @override
  State<BizEditScreen> createState() => _BizEditScreenState();
}

class _BizEditScreenState extends State<BizEditScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _phone, _upi;
  late String _type, _msgLang;

  @override
  void initState() {
    super.initState();
    final b = store.biz;
    _name = TextEditingController(text: b.name);
    _phone = TextEditingController(text: b.ownerPhone);
    _upi = TextEditingController(text: b.upi);
    _type = b.type;
    _msgLang = b.msgLang;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _upi.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    store.updateBiz(Biz(
      name: _name.text.trim(),
      type: _type,
      ownerPhone: _phone.text.trim(),
      upi: _upi.text.trim(),
      msgLang: _msgLang,
    ));
    toast(context, tr('saved'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('business'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _name,
            decoration: InputDecoration(labelText: tr('biz_name')),
            validator: (v) => (v == null || v.trim().isEmpty) ? tr('required') : null,
          ),
          const SizedBox(height: 12),
          BizTypeField(value: _type, onChanged: (v) => _type = v),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: tr('owner_phone'), prefixText: '+91 '),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _upi,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: InputDecoration(labelText: tr('upi'), hintText: 'name@okaxis'),
            validator: (v) {
              final s = (v ?? '').trim();
              if (s.isEmpty) return null;
              return RegExp(r'^[\w.\-]{2,}@[a-zA-Z]{2,}$').hasMatch(s) ? null : 'name@bank';
            },
          ),
          const SizedBox(height: 12),
          MsgLangField(value: _msgLang, onChanged: (v) => _msgLang = v),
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
