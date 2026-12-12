import 'package:mini_bank_app/bank_service.dart';
import 'package:mini_bank_app/models.dart';
import 'package:mini_bank_app/statement.dart';

void main() {
  final service = BankService.sample();
  final account = service.account;

  print('Account ${account.number} - ${account.holder}');
  print('Balance: ${account.balance.toStringAsFixed(2)}');
  print('Available: ${account.available.toStringAsFixed(2)}');

  print('');
  print('Last three transactions:');
  for (final t in service.history().take(3)) {
    print('  ${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-'
        '${t.date.day.toString().padLeft(2, '0')}  ${t.description}  '
        '${t.amount.toStringAsFixed(2)}');
  }

  final now = DateTime.now();
  final statement = monthlyStatement(account, now.year, now.month);
  print('');
  print(formatStatement(account, statement));
}
