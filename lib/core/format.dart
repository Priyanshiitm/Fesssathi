// Date and money helpers. Dates are stored as 'yyyy-mm-dd' strings in local time.

String two(int n) => n.toString().padLeft(2, '0');

String ymd(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

DateTime parseYmd(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// Adds [months] to [d], keeping [anchorDay] where the month allows it
/// (31 Jan -> 28 Feb -> 31 Mar instead of drifting to the 28th).
DateTime addMonths(DateTime d, int months, int anchorDay) {
  final total = d.month - 1 + months;
  final y = d.year + (total ~/ 12);
  final m = total % 12 + 1;
  final last = DateTime(y, m + 1, 0).day;
  return DateTime(y, m, anchorDay > last ? last : anchorDay);
}

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monFull = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];

String fmtDate(String s) {
  final d = parseYmd(s);
  return '${d.day} ${_mon[d.month - 1]} ${d.year}';
}

String fmtShort(String s) {
  final d = parseYmd(s);
  return '${d.day} ${_mon[d.month - 1]}';
}

String monthName(DateTime d) => '${_monFull[d.month - 1]} ${d.year}';
String monthShort(DateTime d) => _mon[d.month - 1];

/// Indian digit grouping: 1,23,456
String rs(num v) {
  final neg = v < 0;
  final s = v.abs().round().toString();
  String out;
  if (s.length <= 3) {
    out = s;
  } else {
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    out = '${parts.join(',')},$last3';
  }
  return '${neg ? '-' : ''}₹$out';
}

String digitsOnly(String s) => s.replaceAll(RegExp(r'\D'), '');

/// Returns a WhatsApp-ready number with country code, or '' if invalid.
String waNumber(String phone) {
  var p = digitsOnly(phone);
  if (p.length == 11 && p.startsWith('0')) p = p.substring(1);
  if (p.length == 10) return '91$p';
  if (p.length == 12 && p.startsWith('91')) return p;
  return p.length >= 10 ? p : '';
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}

String csvCell(Object? v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';
