import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/store.dart';
import '../core/theme.dart';
import 'biz_fields.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _upi = TextEditingController();
  String _type = 'tuition';
  String _msgLang = 'hi';

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _upi.dispose();
    super.dispose();
  }

  void _start() {
    if (!_form.currentState!.validate()) return;
    store.finishOnboarding(
      Biz(
        name: _name.text.trim(),
        type: _type,
        ownerPhone: _phone.text.trim(),
        upi: _upi.text.trim(),
        msgLang: _msgLang,
      ),
      store.uiLang,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Align(
              alignment: Alignment.centerRight,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'hi', label: Text('हिंदी')),
                ],
                selected: {store.uiLang},
                onSelectionChanged: (s) => setState(() => store.setUiLang(s.first)),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: kRed,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kGold, width: 3),
              ),
              child: const Center(
                  child: Text('₹', style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800))),
            ),
            const SizedBox(height: 16),
            Text(tr('welcome'), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(tr('welcome_sub')),
            const SizedBox(height: 24),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: tr('biz_name'), hintText: 'Shree Tutorials, Kothrud'),
              validator: (v) => (v == null || v.trim().isEmpty) ? tr('required') : null,
            ),
            const SizedBox(height: 12),
            BizTypeField(value: _type, onChanged: (v) => _type = v),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
              decoration: InputDecoration(labelText: tr('owner_phone'), prefixText: '+91 '),
              validator: (v) {
                final d = digitsOnly(v ?? '');
                if (d.isEmpty) return null;
                return waNumber(d).isEmpty ? tr('bad_phone') : null;
              },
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
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: _start,
              child: Text(tr('start')),
            ),
          ]),
        ),
      ),
    );
  }
}
