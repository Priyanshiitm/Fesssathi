import 'package:flutter/material.dart';

import '../core/i18n.dart';

/// Business type and language pickers shared by onboarding and settings.
const bizTypes = ['tuition', 'gym', 'pg', 'academy', 'other'];

class BizTypeField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const BizTypeField({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: bizTypes.contains(value) ? value : 'other',
      decoration: InputDecoration(labelText: tr('biz_type'), prefixIcon: const Icon(Icons.storefront_outlined)),
      items: bizTypes.map((t) => DropdownMenuItem(value: t, child: Text(tr('t_$t')))).toList(),
      onChanged: (v) => onChanged(v ?? 'other'),
    );
  }
}

class MsgLangField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const MsgLangField({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: tr('msg_lang'), prefixIcon: const Icon(Icons.translate)),
      items: const [
        DropdownMenuItem(value: 'hi', child: Text('Hinglish (Namaste ji...)')),
        DropdownMenuItem(value: 'en', child: Text('English')),
        DropdownMenuItem(value: 'mr', child: Text('मराठी')),
      ],
      onChanged: (v) => onChanged(v ?? 'hi'),
    );
  }
}
