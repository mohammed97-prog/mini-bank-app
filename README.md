# mini-bank-app

A small Flutter app that shows an account balance, a transaction list and a
transfer dialog. All data is mock data kept in memory.

## Run

```
flutter pub get
flutter run
flutter test
```

## Structure

- `lib/models.dart` account and transaction types
- `lib/bank_service.dart` balance, transfer, history and standing order logic:
  `runStandingOrders` pays every order due on or before a date, oldest first,
  skips one the balance cannot cover and moves its next due date on by a month
- `lib/statement.dart` account statement for a date range: opening balance,
  one line per transaction with a running balance, totals and closing balance;
  `monthlyStatement` builds it for a calendar month and
  `statementCsv` exports the lines as CSV and
  `totalsByType` adds them up per transaction type
- `lib/main.dart` UI
- `test/` unit tests for the service and the statement

## Notes

This is a learning project, not a real banking client. There is no
authentication or backend.
