# mini-bank-app

A small Flutter app that shows an account balance, a transaction list and a
transfer dialog. All data is mock data kept in memory.

## Status

The app runs: the three tabs below were built and opened in a browser from this
source, with the statements tab on December 2026. Everything is mock data in
memory, so nothing survives a restart.

## Run the app

The app code lives in `lib/`; the repository keeps no generated platform
folders. Create a runner for your platform once, then run:

```
flutter pub get
flutter create --platforms=web .
flutter run -d chrome
```

## The app

- **Account** shows what is available to spend, the balance, the overdraft
  limit and how much of it is used, then the transactions newest first. The
  Transfer button opens the transfer dialog, which refuses an amount above the
  available balance and says how much is available. The Deposit button pays
  money in over the counter.
- **Orders** lists the standing orders with the day of the month each one is
  due on and its next due date, adds one, and runs the ones due up to a date
  you pick. The run shows each order paid or
  skipped with the reason. An order can be paused: it stays in the list but is
  not paid and its due date does not move on, so it is still due when it is
  resumed. A standing order keeps the day of the month it was set for: when a
  month is too short to hold that day it falls on the month's last day, and the
  month after returns to its own day, so an order due on the 31st runs on 31
  January, 28 February and then 31 March rather than drifting to the 28th.
- **Statements** shows one month at a time with a running balance, the totals
  in and out, the totals per transaction type, and the interest the month earns
  on its lowest balance at the rate you type. Post interest adds that interest
  to the account as a deposit dated the last day of the month, refuses a month
  that earned nothing, and will not pay the same month twice. The statement is
  also there as printed text and as CSV, each with a copy button. The same
  tab prices the overdraft: the days the account ended below zero, added up at
  an overdraft rate over a 365 day year, with a button that puts the charge on
  the account as a fee dated the last day of the month. A month that never went
  below zero, or a day that dipped and was covered again by its last
  transaction, is not charged.

The logic is covered by the unit tests, and `dart run example/main.dart` prints
a statement from the sample data.

## Structure

- `lib/models.dart` account and transaction types, including the agreed
  overdraft limit: `available` is the balance plus that limit and
  `overdraftUsed` is the part of the balance drawn from it
- `lib/bank_service.dart` balance, transfer, history and standing order logic:
  `runStandingOrders` pays every order due on or before a date, oldest first,
  skips one the available balance cannot cover and moves its next due date on
  by a month, and leaves a paused order alone. `nextMonth` moves a due date on,
  taking the order's `anchorDay` so a short month does not move the day for
  good. `setOrderPaused` pauses or
  resumes one. Transfers and standing orders both stop at the overdraft limit.
- `lib/statement.dart` account statement for a date range: opening balance,
  one line per transaction with a running balance, totals and closing balance;
  `monthlyStatement` builds it for a calendar month and
  `statementCsv` exports the lines as CSV and
  `totalsByType` adds them up per transaction type
- `lib/interest.dart` interest for a calendar month worked out on the lowest
  balance the account held that month, with the label used on the statement,
  and `overdraftCharge`, the fee side: the balances of the days that ended
  below zero added up at a yearly rate over 365 days
- `lib/bank_service.dart` `postInterest` puts a month's interest on the account
  as a deposit dated the last day of that month, and `interestPosted` says
  whether a month is already there. `postOverdraftCharge` does the same for the
  fee side, as a `fee` transaction, and `overdraftChargePosted` stops the same
  month being charged twice
- `lib/main.dart` UI
- `test/` unit tests for the service, the statement and posting interest
  (`post_interest_test.dart` covers the posted amount, the date, the statement
  it lands in, the empty month and the double posting)

## Notes

The demo account carries an agreed overdraft limit of 2,000, so a transfer can
take the balance below zero and the overdraft charge has something to work on.
Every figure is mock data.

This is a learning project, not a real banking client. There is no
authentication or backend.
