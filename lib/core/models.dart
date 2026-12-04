class Biz {
  String name;
  String type; // tuition | gym | pg | academy | other
  String ownerPhone;
  String upi;
  String msgLang; // hi | en | mr

  Biz({this.name = '', this.type = 'tuition', this.ownerPhone = '', this.upi = '', this.msgLang = 'hi'});

  Map<String, dynamic> toJson() =>
      {'name': name, 'type': type, 'ownerPhone': ownerPhone, 'upi': upi, 'msgLang': msgLang};

  factory Biz.fromJson(Map<String, dynamic> j) => Biz(
        name: (j['name'] ?? '') as String,
        type: (j['type'] ?? 'tuition') as String,
        ownerPhone: (j['ownerPhone'] ?? '') as String,
        upi: (j['upi'] ?? '') as String,
        msgLang: (j['msgLang'] ?? 'hi') as String,
      );
}

class Member {
  String id;
  String name;
  String phone;
  String batch;
  String notes;
  double fee;
  int planMonths;
  int anchorDay;
  String nextCharge; // date the next fee becomes due
  String? lastCharge; // date the most recent fee became due
  double charged; // total fees charged so far
  bool active;
  String joined;

  Member({
    required this.id,
    required this.name,
    this.phone = '',
    this.batch = '',
    this.notes = '',
    required this.fee,
    this.planMonths = 1,
    required this.anchorDay,
    required this.nextCharge,
    this.lastCharge,
    this.charged = 0,
    this.active = true,
    required this.joined,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'batch': batch,
        'notes': notes,
        'fee': fee,
        'planMonths': planMonths,
        'anchorDay': anchorDay,
        'nextCharge': nextCharge,
        'lastCharge': lastCharge,
        'charged': charged,
        'active': active,
        'joined': joined,
      };

  factory Member.fromJson(Map<String, dynamic> j) => Member(
        id: j['id'] as String,
        name: (j['name'] ?? '') as String,
        phone: (j['phone'] ?? '') as String,
        batch: (j['batch'] ?? '') as String,
        notes: (j['notes'] ?? '') as String,
        fee: ((j['fee'] ?? 0) as num).toDouble(),
        planMonths: ((j['planMonths'] ?? 1) as num).toInt(),
        anchorDay: ((j['anchorDay'] ?? 1) as num).toInt(),
        nextCharge: j['nextCharge'] as String,
        lastCharge: j['lastCharge'] as String?,
        charged: ((j['charged'] ?? 0) as num).toDouble(),
        active: (j['active'] ?? true) as bool,
        joined: (j['joined'] ?? j['nextCharge']) as String,
      );
}

class Payment {
  String id;
  String memberId;
  String memberName; // kept so history survives a deleted member
  String date;
  double amount;
  String mode; // UPI | Cash | Bank | Other
  String note;
  int receiptNo;

  Payment({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.date,
    required this.amount,
    this.mode = 'UPI',
    this.note = '',
    required this.receiptNo,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'memberId': memberId,
        'memberName': memberName,
        'date': date,
        'amount': amount,
        'mode': mode,
        'note': note,
        'receiptNo': receiptNo,
      };

  factory Payment.fromJson(Map<String, dynamic> j) => Payment(
        id: j['id'] as String,
        memberId: j['memberId'] as String,
        memberName: (j['memberName'] ?? '') as String,
        date: j['date'] as String,
        amount: ((j['amount'] ?? 0) as num).toDouble(),
        mode: (j['mode'] ?? 'UPI') as String,
        note: (j['note'] ?? '') as String,
        receiptNo: ((j['receiptNo'] ?? 0) as num).toInt(),
      );
}

enum DueState { overdue, soon, clear, inactive }

class MemberStatus {
  final DueState state;
  final double outstanding; // > 0 means money owed, < 0 means advance paid
  final int days; // overdue: days since due; soon/clear: days until next due
  const MemberStatus(this.state, this.outstanding, this.days);
}

class MonthStats {
  double collected = 0;
  double pending = 0;
  int overdue = 0;
  int dueSoon = 0;
  int active = 0;
  double get progress => collected + pending <= 0 ? 0 : collected / (collected + pending);
}
