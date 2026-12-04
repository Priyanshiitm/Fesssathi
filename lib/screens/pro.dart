import 'package:flutter/material.dart';

import '../core/actions.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';

void showProDialog(BuildContext context, String reason) {
  showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.workspace_premium, color: kGold, size: 40),
      title: Text(tr('pro')),
      content: Text(reason),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('cancel'))),
        FilledButton(
          onPressed: () {
            Navigator.pop(c);
            Navigator.push(context, MaterialPageRoute(builder: (_) => const ProScreen()));
          },
          child: Text(tr('go_pro')),
        ),
      ],
    ),
  );
}

class ProScreen extends StatefulWidget {
  const ProScreen({super.key});

  @override
  State<ProScreen> createState() => _ProScreenState();
}

class _ProScreenState extends State<ProScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _activate() {
    if (store.activatePro(_code.text)) {
      toast(context, tr('code_ok'));
      setState(() {});
    } else {
      toast(context, tr('code_bad'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final until = store.proUntil;
    final features = store.uiLang == 'hi'
        ? [
            'अनलिमिटेड मेंबर (फ्री में $kFreeLimit तक)',
            'एक बटन से सभी बकाया वालों को रिमाइंडर',
            'एक्सेल (CSV) में पूरा डेटा',
            'प्राथमिकता से व्हाट्सऐप सपोर्ट',
          ]
        : [
            'Unlimited members (free plan: $kFreeLimit)',
            'Remind all overdue members in one go',
            'Export members & payments to Excel (CSV)',
            'Priority WhatsApp support',
          ];
    return Scaffold(
      appBar: AppBar(title: Text(tr('pro'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [kRed, kRedDark]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: kGold, width: 2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.workspace_premium, color: kGold, size: 36),
            const SizedBox(height: 8),
            Text(store.isPro && until != null ? '${tr('pro_active')} ${fmtDate(ymd(until))}' : tr('pro'),
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('$kPriceMonthly  ·  $kPriceYearly',
                style: TextStyle(color: Color(0xFFFFE3B0), fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            ...features.map((f) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.check_circle, color: kGold, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(f, style: const TextStyle(color: Colors.white))),
                  ]),
                )),
          ]),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: Text(store.shopId, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.5, fontSize: 18)),
            subtitle: Text(tr('shop_id')),
            trailing: IconButton(icon: const Icon(Icons.copy), onPressed: () => copyText(context, store.shopId)),
          ),
        ),
        const SizedBox(height: 8),
        Text(tr('buy_steps')),
        if (kSellerUpi.isNotEmpty) ...[
          const SizedBox(height: 8),
          SelectableText('UPI: $kSellerUpi', style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
        if (kSellerWhatsApp.isNotEmpty) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F8F4E), minimumSize: const Size.fromHeight(48)),
            onPressed: () => openWhatsApp(context, kSellerWhatsApp,
                'FeeSaathi Pro\nShop ID: ${store.shopId}\nBusiness: ${store.biz.name}'),
            icon: const Icon(Icons.chat_outlined),
            label: Text(tr('buy_wa')),
          ),
        ],
        const SizedBox(height: 20),
        TextField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: tr('enter_code'), hintText: '2712-ABCD1234'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: _activate,
          child: Text(tr('activate')),
        ),
      ]),
    );
  }
}
