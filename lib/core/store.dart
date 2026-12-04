import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'format.dart';
import 'models.dart';

final AppStore store = AppStore();

class AppStore extends ChangeNotifier {
  Biz biz = Biz();
  List<Member> members = [];
  List<Payment> payments = [];
  String uiLang = 'en'; // en | hi
  bool onboarded = false;
  String shopId = '';
  String proCode = '';
  int nextReceipt = 1;

  SharedPreferences? _prefs;
  Map<String, double> _paid = {};

  // ---------- persistence ----------

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString('data');
    if (raw != null) {
      try {
        _fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        // corrupted data: keep a copy, start clean
        await _prefs!.setString('data_corrupt_${DateTime.now().millisecondsSinceEpoch}', raw);
      }
    }
    if (shopId.isEmpty) shopId = _newShopId();
    accrueAll();
    _reindex();
    await _save();
  }

  Map<String, dynamic> toJson() => {
        'app': 'feesaathi',
        'v': 1,
        'biz': biz.toJson(),
        'members': members.map((m) => m.toJson()).toList(),
        'payments': payments.map((p) => p.toJson()).toList(),
        'uiLang': uiLang,
        'onboarded': onboarded,
        'shopId': shopId,
        'proCode': proCode,
        'nextReceipt': nextReceipt,
      };

  void _fromJson(Map<String, dynamic> j) {
    biz = Biz.fromJson((j['biz'] ?? <String, dynamic>{}) as Map<String, dynamic>);
    members = ((j['members'] ?? []) as List).map((e) => Member.fromJson(e as Map<String, dynamic>)).toList();
    payments = ((j['payments'] ?? []) as List).map((e) => Payment.fromJson(e as Map<String, dynamic>)).toList();
    uiLang = (j['uiLang'] ?? 'en') as String;
    onboarded = (j['onboarded'] ?? false) as bool;
    shopId = (j['shopId'] ?? '') as String;
    proCode = (j['proCode'] ?? '') as String;
    nextReceipt = ((j['nextReceipt'] ?? 1) as num).toInt();
  }

  Future<void> _save() async {
    await _prefs?.setString('data', jsonEncode(toJson()));
  }

  void _commit() {
    _reindex();
    notifyListeners();
    _save();
  }

  void _reindex() {
    final m = <String, double>{};
    for (final p in payments) {
      m[p.memberId] = (m[p.memberId] ?? 0) + p.amount;
    }
    _paid = m;
  }

  String snapshot() => jsonEncode(toJson());

  void restoreSnapshot(String s) {
    _fromJson(jsonDecode(s) as Map<String, dynamic>);
    _commit();
  }

  /// Restores from a backup file. Returns false if the file is not a FeeSaathi backup.
  bool importBackup(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['app'] != 'feesaathi') return false;
      final keepShop = shopId;
      final keepCode = proCode;
      _fromJson(j);
      if (shopId.isEmpty) shopId = keepShop;
      if (proCode.isEmpty) proCode = keepCode;
      onboarded = true;
      accrueAll();
      _commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------- ids ----------

  String _id(String prefix) {
    final r = Random();
    return '$prefix${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${r.nextInt(1 << 20).toRadixString(36)}';
  }

  String _newShopId() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return 'FS${List.generate(6, (_) => chars[r.nextInt(chars.length)]).join()}';
  }

  // ---------- settings ----------

  void finishOnboarding(Biz b, String lang) {
    biz = b;
    uiLang = lang;
    onboarded = true;
    _commit();
  }

  void updateBiz(Biz b) {
    biz = b;
    _commit();
  }

  void setUiLang(String l) {
    uiLang = l;
    _commit();
  }

  // ---------- Pro ----------

  static String proSig(String shop, String yymm) {
    final h = Hmac(sha256, utf8.encode(kProSecret)).convert(utf8.encode('$shop|$yymm'));
    return h.toString().substring(0, 8).toUpperCase();
  }

  /// Code format: YYMM-XXXXXXXX, valid until the end of month YYMM. 9912 = lifetime.
  static DateTime? validUntil(String code, String shop) {
    final c = code.trim().toUpperCase().replaceAll(' ', '');
    final m = RegExp(r'^(\d{4})-?([0-9A-F]{8})$').firstMatch(c);
    if (m == null) return null;
    final yymm = m.group(1)!;
    if (proSig(shop, yymm) != m.group(2)) return null;
    final yy = int.parse(yymm.substring(0, 2));
    final mm = int.parse(yymm.substring(2));
    if (mm < 1 || mm > 12) return null;
    return DateTime(2000 + yy, mm + 1, 0);
  }

  DateTime? get proUntil => validUntil(proCode, shopId);
  bool get isPro {
    final u = proUntil;
    return u != null && !today().isAfter(u);
  }

  bool activatePro(String code) {
    final u = validUntil(code, shopId);
    if (u == null || today().isAfter(u)) return false;
    proCode = code.trim().toUpperCase();
    _commit();
    return true;
  }

  int get activeCount => members.where((m) => m.active).length;
  bool get canAddMember => isPro || activeCount < kFreeLimit;

  // ---------- fees logic ----------

  void _accrue(Member m) {
    if (!m.active) return;
    final t = today();
    var n = parseYmd(m.nextCharge);
    var guard = 0;
    while (!n.isAfter(t) && guard < 400) {
      m.charged += m.fee;
      m.lastCharge = ymd(n);
      n = addMonths(n, m.planMonths, m.anchorDay);
      guard++;
    }
    m.nextCharge = ymd(n);
  }

  /// Adds fees that became due since the app was last opened.
  void accrueAll() {
    for (final m in members) {
      _accrue(m);
    }
  }

  /// Call when the app comes back to the foreground (dates may have changed).
  void refreshDay() {
    accrueAll();
    _commit();
  }

  double paidBy(String memberId) => _paid[memberId] ?? 0;
  double outstanding(Member m) => m.charged - paidBy(m.id);

  MemberStatus statusOf(Member m) {
    if (!m.active) return MemberStatus(DueState.inactive, outstanding(m), 0);
    final out = outstanding(m);
    final t = today();
    if (out > 0.5) {
      final since = m.lastCharge == null ? 0 : daysBetween(parseYmd(m.lastCharge!), t);
      return MemberStatus(DueState.overdue, out, since);
    }
    final until = daysBetween(t, parseYmd(m.nextCharge));
    if (until <= 7) return MemberStatus(DueState.soon, out, until);
    return MemberStatus(DueState.clear, out, until);
  }

  /// Amount to ask for in a reminder: what is owed, or the upcoming fee minus any advance.
  double askAmount(Member m) {
    final out = outstanding(m);
    if (out > 0.5) return out;
    final upcoming = m.fee + out;
    return upcoming > 0 ? upcoming : m.fee;
  }

  Member? memberById(String id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  List<String> get batches {
    final s = members.map((m) => m.batch.trim()).where((b) => b.isNotEmpty).toSet().toList();
    s.sort();
    return s;
  }

  Member addMember({
    required String name,
    required String phone,
    required String batch,
    required String notes,
    required double fee,
    required int planMonths,
    required DateTime firstDue,
    required bool paidNow,
    required String payMode,
  }) {
    final m = Member(
      id: _id('m'),
      name: name,
      phone: phone,
      batch: batch,
      notes: notes,
      fee: fee,
      planMonths: planMonths,
      anchorDay: firstDue.day,
      nextCharge: ymd(firstDue),
      joined: ymd(today()),
    );
    _accrue(m);
    members.add(m);
    if (paidNow) {
      // Pay for the period that just started (or the upcoming one if it starts later).
      if (m.charged <= 0) {
        m.charged += m.fee;
        m.lastCharge = m.nextCharge;
        m.nextCharge = ymd(addMonths(parseYmd(m.nextCharge), m.planMonths, m.anchorDay));
      }
      _addPayment(m, fee, payMode, ymd(today()), '');
    }
    _commit();
    return m;
  }

  void updateMember(Member m,
      {required String name,
      required String phone,
      required String batch,
      required String notes,
      required double fee,
      required int planMonths,
      required DateTime nextDue}) {
    m
      ..name = name
      ..phone = phone
      ..batch = batch
      ..notes = notes
      ..fee = fee
      ..planMonths = planMonths
      ..anchorDay = nextDue.day
      ..nextCharge = ymd(nextDue);
    for (final p in payments) {
      if (p.memberId == m.id) p.memberName = name;
    }
    _accrue(m);
    _commit();
  }

  void setActive(Member m, bool active) {
    m.active = active;
    if (active) {
      final t = today();
      if (parseYmd(m.nextCharge).isBefore(t)) {
        m.nextCharge = ymd(t);
        m.anchorDay = t.day;
      }
      _accrue(m);
    }
    _commit();
  }

  /// Writes off what a member owes (e.g. they left without paying).
  void writeOff(Member m) {
    final out = outstanding(m);
    if (out > 0) m.charged -= out;
    _commit();
  }

  void deleteMember(Member m) {
    members.removeWhere((x) => x.id == m.id);
    _commit();
  }

  Payment _addPayment(Member m, double amount, String mode, String date, String note) {
    final p = Payment(
      id: _id('p'),
      memberId: m.id,
      memberName: m.name,
      date: date,
      amount: amount,
      mode: mode,
      note: note,
      receiptNo: nextReceipt++,
    );
    payments.add(p);
    return p;
  }

  Payment recordPayment(Member m, double amount, String mode, String date, String note) {
    final p = _addPayment(m, amount, mode, date, note);
    _commit();
    return p;
  }

  void deletePayment(Payment p) {
    payments.removeWhere((x) => x.id == p.id);
    _commit();
  }

  List<Payment> paymentsOf(String memberId) {
    final l = payments.where((p) => p.memberId == memberId).toList();
    l.sort((a, b) => b.date.compareTo(a.date));
    return l;
  }

  List<Payment> paymentsInMonth(int year, int month) {
    final prefix = '$year-${two(month)}';
    final l = payments.where((p) => p.date.startsWith(prefix)).toList();
    l.sort((a, b) {
      final c = b.date.compareTo(a.date);
      return c != 0 ? c : b.receiptNo.compareTo(a.receiptNo);
    });
    return l;
  }

  double collectedIn(int year, int month) =>
      paymentsInMonth(year, month).fold(0.0, (a, p) => a + p.amount);

  MonthStats monthStats() {
    final s = MonthStats();
    final t = today();
    final monthEnd = DateTime(t.year, t.month + 1, 0);
    s.collected = collectedIn(t.year, t.month);
    for (final m in members) {
      if (!m.active) continue;
      s.active++;
      final st = statusOf(m);
      if (st.state == DueState.overdue) {
        s.overdue++;
        s.pending += st.outstanding;
      } else {
        if (st.state == DueState.soon) s.dueSoon++;
        if (!parseYmd(m.nextCharge).isAfter(monthEnd)) {
          final up = m.fee + st.outstanding;
          if (up > 0) s.pending += up;
        }
      }
    }
    return s;
  }

  /// Collected amount for the last [n] months, oldest first.
  List<MapEntry<DateTime, double>> monthlyTrend(int n) {
    final t = today();
    return List.generate(n, (i) {
      final d = DateTime(t.year, t.month - (n - 1 - i), 1);
      return MapEntry(d, collectedIn(d.year, d.month));
    });
  }

  List<Member> needsAttention() {
    final l = members.where((m) {
      final s = statusOf(m).state;
      return s == DueState.overdue || s == DueState.soon;
    }).toList();
    l.sort((a, b) => _rank(a).compareTo(_rank(b)));
    return l;
  }

  /// Overdue first (longest first), then due soonest.
  int _rank(Member m) {
    final s = statusOf(m);
    switch (s.state) {
      case DueState.overdue:
        return -100000 - s.days;
      case DueState.soon:
        return s.days;
      case DueState.clear:
        return 1000 + s.days;
      case DueState.inactive:
        return 1000000;
    }
  }

  List<Member> sortedMembers() {
    final l = [...members];
    l.sort((a, b) {
      final c = _rank(a).compareTo(_rank(b));
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return l;
  }

  String membersCsv() {
    final b = StringBuffer('Name,Phone,Batch,Plan (months),Fee,Next due,Total charged,Total paid,Outstanding,Status\n');
    for (final m in sortedMembers()) {
      b.writeln([
        csvCell(m.name),
        csvCell(m.phone),
        csvCell(m.batch),
        m.planMonths,
        m.fee.round(),
        m.nextCharge,
        m.charged.round(),
        paidBy(m.id).round(),
        outstanding(m).round(),
        m.active ? statusOf(m).state.name : 'inactive',
      ].join(','));
    }
    return b.toString();
  }

  String paymentsCsv() {
    final l = [...payments]..sort((a, b) => a.date.compareTo(b.date));
    final b = StringBuffer('Receipt no,Date,Member,Amount,Mode,Note\n');
    for (final p in l) {
      b.writeln([p.receiptNo, p.date, csvCell(p.memberName), p.amount.round(), p.mode, csvCell(p.note)].join(','));
    }
    return b.toString();
  }

  // ---------- sample data ----------

  void loadSample() {
    final t = today();
    DateTime d(int n) => t.add(Duration(days: n));
    Member mk(String name, String phone, String batch, double fee, int plan, int firstDueOffset) {
      final f = d(firstDueOffset);
      final m = Member(
          id: _id('m'),
          name: name,
          phone: phone,
          batch: batch,
          fee: fee,
          planMonths: plan,
          anchorDay: f.day,
          nextCharge: ymd(f),
          joined: ymd(f));
      _accrue(m);
      members.add(m);
      return m;
    }

    final a = mk('Aarav Joshi', '9822011223', 'Class 10 Maths', 1800, 1, -66);
    final b = mk('Sneha Patil', '9850044556', 'Class 12 Physics', 2200, 1, -62);
    final c = mk('Kabir Shaikh', '9765012345', 'Morning batch', 1200, 1, -60);
    final e = mk('Isha Deshmukh', '9822077889', 'Class 10 Maths', 1800, 1, -57);
    final f = mk('Rohan Kulkarni', '9881099001', 'Evening batch', 1500, 1, -85);
    final g = mk('Tanvi More', '9960033221', 'Class 12 Physics', 6000, 3, -50);
    final h = mk('Meera Gokhale', '9890066778', 'Morning batch', 1200, 1, -38);
    for (final m in [a, b, c, e, f, g, h]) {
      // pay all but the latest cycle for some, everything for others
      final full = m == c || m == e || m == g || m == h;
      final cycles = (m.charged / m.fee).round();
      final payCycles = full ? cycles : cycles - 1;
      for (var i = 0; i < payCycles; i++) {
        final pd = addMonths(parseYmd(m.joined), i * m.planMonths, m.anchorDay).add(const Duration(days: 2));
        _addPayment(m, m.fee, i.isEven ? 'UPI' : 'Cash', ymd(pd.isAfter(t) ? t : pd), '');
      }
    }
    if (biz.name.isEmpty) biz.name = 'Shree Tutorials';
    _commit();
  }

  void clearAll() {
    members = [];
    payments = [];
    nextReceipt = 1;
    _commit();
  }
}
