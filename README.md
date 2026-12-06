# mini-bank-app

A small Flutter app that shows an account balance, a transaction list and a
transfer dialog. All data is mock data kept in memory.

## Run

```
flutter pub get
flutter run
flutter test
```

Flutter is not installed on the machine this was built on, so the UI has not
been run. The service and statement logic is covered by the unit tests, and
`dart run example/main.dart` prints a statement from the sample data.

## Structure

- `lib/models.dart` account and transaction types, including the agreed
  overdraft limit: `available` is the balance plus that limit and
  `overdraftUsed` is the part of the balance drawn from it
- `lib/bank_service.dart` balance, transfer, history and standing order logic:
  `runStandingOrders` pays every order due on or before a date, oldest first,
  skips one the available balance cannot cover and moves its next due date on
  by a month. Transfers and standing orders both stop at the overdraft limit.
- `lib/statement.dart` account statement for a date range: opening balance,
  one line per transaction with a running balance, totals and closing balance;
  `monthlyStatement` builds it for a calendar month and
  `statementCsv` exports the lines as CSV and
  `totalsByType` adds them up per transaction type
- `lib/interest.dart` interest for a calendar month worked out on the lowest
  balance the account held that month, with the label used on the statement
- `lib/main.dart` UI
- `test/` unit tests for the service and the statement

## Notes

This is a learning project, not a real banking client. There is no
authentication or backend.
