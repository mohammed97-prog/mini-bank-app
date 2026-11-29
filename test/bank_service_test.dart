import 'package:flutter_test/flutter_test.dart';
import 'package:mini_bank_app/bank_service.dart';

void main() {
  test('transfer reduces balance', () {
    final s = BankService.sample();
    final before = s.account.balance;
    s.transfer('Ali', 100);
    expect(s.account.balance, before - 100);
  });

  test('transfer above balance is rejected', () {
    final s = BankService.sample();
    expect(() => s.transfer('Ali', s.account.balance + 1),
        throwsA(isA<InsufficientFunds>()));
  });

  test('history is newest first', () {
    final s = BankService.sample();
    final h = s.history();
    expect(h.first.date.isAfter(h.last.date), isTrue);
  });
}
