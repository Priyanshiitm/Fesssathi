import 'format.dart';
import 'models.dart';
import 'store.dart';

/// WhatsApp message texts in the reminder language chosen in Settings.

String reminderText(Member m) {
  final b = store.biz;
  final shop = b.name.isEmpty ? 'FeeSaathi' : b.name;
  final st = store.statusOf(m);
  final amt = rs(store.askAmount(m));
  final overdue = st.state == DueState.overdue;
  final date = overdue ? fmtDate(m.lastCharge ?? m.nextCharge) : fmtDate(m.nextCharge);
  final upi = b.upi.trim();
  switch (b.msgLang) {
    case 'en': {
      final line = overdue
          ? 'This is a reminder from $shop that your fee of $amt was due on $date.'
          : 'A gentle reminder from $shop: your fee of $amt is due on $date.';
      final pay = upi.isNotEmpty ? '\n\nPay by UPI: $upi' : '';
      return 'Hello ${m.name},\n$line$pay\n\nPlease ignore if already paid. Thank you!';
    }
    case 'mr': {
      final line = overdue
          ? '$shop कडून आठवण: तुमची $amt फी $date रोजी देय होती.'
          : '$shop कडून आठवण: तुमची $amt फी $date रोजी देय आहे.';
      final pay = upi.isNotEmpty ? '\n\nUPI ने भरा: $upi' : '';
      return 'नमस्कार ${m.name},\n$line$pay\n\nआधीच भरली असल्यास दुर्लक्ष करा. धन्यवाद!';
    }
    default: {
      final line = overdue
          ? '$shop ki taraf se yaad dilana tha: aapki $amt fees $date ko due thi.'
          : '$shop ki taraf se yaad dilana tha: aapki $amt fees $date ko due hai.';
      final pay = upi.isNotEmpty ? '\n\nUPI se pay karein: $upi' : '';
      return 'Namaste ${m.name} ji,\n$line$pay\n\nAgar pay kar diya hai to ignore karein. Dhanyavaad!';
    }
  }
}

String receiptText(Payment p, Member? m) {
  final b = store.biz;
  final shop = b.name.isEmpty ? 'FeeSaathi' : b.name;
  final bal = m == null ? null : store.outstanding(m);
  final thanks = b.msgLang == 'en' ? 'Thank you!' : (b.msgLang == 'mr' ? 'धन्यवाद!' : 'Dhanyavaad!');
  final lines = <String>[
    '*$shop*',
    'Fee Receipt No. ${p.receiptNo}',
    '----------------------',
    'Name: ${p.memberName}',
    if (m != null && m.batch.isNotEmpty) 'Batch: ${m.batch}',
    'Amount: ${rs(p.amount)}',
    'Paid by: ${p.mode}',
    'Date: ${fmtDate(p.date)}',
    if (p.note.isNotEmpty) 'Note: ${p.note}',
    if (bal != null && bal > 0.5) 'Balance due: ${rs(bal)}',
    if (bal != null && bal <= 0.5 && m != null) 'Next fee due: ${fmtDate(m.nextCharge)}',
    '----------------------',
    thanks,
    '_Sent via FeeSaathi_',
  ];
  return lines.join('\n');
}

String monthReport(int year, int month) {
  final list = store.paymentsInMonth(year, month);
  final total = list.fold<double>(0, (a, p) => a + p.amount);
  final byMode = <String, double>{};
  for (final p in list) {
    byMode[p.mode] = (byMode[p.mode] ?? 0) + p.amount;
  }
  final s = store.monthStats();
  final shop = store.biz.name.isEmpty ? 'FeeSaathi' : store.biz.name;
  return [
    '*$shop — ${monthName(DateTime(year, month))}*',
    'Collected: ${rs(total)} from ${list.length} payments',
    ...byMode.entries.map((e) => '  ${e.key}: ${rs(e.value)}'),
    'Active members: ${s.active}',
    'Overdue members: ${s.overdue}',
    'Still to collect: ${rs(s.pending)}',
    '_FeeSaathi_',
  ].join('\n');
}

Uri whatsappUri(String phone, String text) {
  final n = waNumber(phone);
  return Uri.parse('https://wa.me/$n?text=${Uri.encodeComponent(text)}');
}
