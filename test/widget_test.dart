import 'package:feesaathi/core/format.dart';
import 'package:feesaathi/core/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Indian money format', () {
    expect(rs(0), '₹0');
    expect(rs(1500), '₹1,500');
    expect(rs(123456), '₹1,23,456');
    expect(rs(12345678), '₹1,23,45,678');
  });

  test('month adding keeps anchor day', () {
    final feb = addMonths(DateTime(2027, 1, 31), 1, 31);
    expect(feb, DateTime(2027, 2, 28));
    expect(addMonths(feb, 1, 31), DateTime(2027, 3, 31));
    expect(addMonths(DateTime(2026, 11, 15), 3, 15), DateTime(2027, 2, 15));
  });

  test('Pro code round trip', () {
    final sig = AppStore.proSig('FSABC234', '9912');
    expect(AppStore.validUntil('9912-$sig', 'FSABC234'), isNotNull);
    expect(AppStore.validUntil('9912-$sig', 'FSOTHER1'), isNull);
  });
}
