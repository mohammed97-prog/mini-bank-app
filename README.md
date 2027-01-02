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
- **Account** shows the balance, the agreed limit and how much of it is used,
  what this calendar month has come in and gone out and what the month before
  came to, so a month that is heavier or lighter than usual shows without two
  statements being read side by side,
  then the next standing order due, with its amount, its date and how many
  days away it is, or says there is none. Paused orders are left out of that line because they are not paid.
- **Orders** lists the standing orders with the day of the month each one is
  due on and its next due date, adds one, and runs the ones due up to a date
  you pick, and says how many orders and how much are due in the next thirty
  days and whether the balance covers them, counting the agreed limit, or by
  how much it falls short. Each order in that window also says what the balance
  is left at once it is paid, working down the orders in due order, and the
  screen names the first order the balance cannot cover: a single shortfall
  figure says the window breaks, the run down says where, and everything
  before that order still gets paid. A line above the list previews the next
  run to today: how many orders it would pay and how many it would skip,
  worked out without touching the balance or the due dates. The list exports as CSV in due order, with each order's day of the
  month, next due date and whether it is paused, so it can go into a
  spreadsheet. The run shows each order paid or
  skipped with the reason. An order can be paused: it stays in the list but is
  not paid and its due date does not move on, so it is still due when it is
  resumed. A standing order keeps the day of the month it was set for: when a
  month is too short to hold that day it falls on the month's last day, and the
  month after returns to its own day, so an order due on the 31st runs on 31
  January, 28 February and then 31 March rather than drifting to the 28th.
- **Statements** shows one month at a time with a running balance, the totals
  in and out, and the totals per transaction type, then the statement as
  printed text and as CSV, each with a copy button. A search box narrows the
  lines to those whose description contains what you type, and says how many
  of the month's lines match with the money in and the money out among them,
  without changing the month's totals. A search for one payee therefore shows
  what that payee came to, which the month's own totals cannot say. The CSV
  block follows the search: it exports the matched lines, keeping the balance
  each of them left in the month, so a narrowed list can be sent on as a
  spreadsheet. The orders CSV carries a balance_after column too, the balance
  the run down leaves after each order, so the file shows which order the money
  runs out at, and a total line at the end of the orders. A covered column says
  which of those orders the balance covers and which it does not. The Orders tab also
  says how many orders are paused and what they are not paying, and how many
  orders there are and what they come to a month, and what the money goes to
  by payee, biggest first. The orders CSV can carry a days_until_due column,
  so a spreadsheet sorts by what is urgent rather than by date. The payees
  export as their own CSV, biggest first, with a total. Above the lines the month names its largest
  line, with the amount and the date, which is where a reader looks first when a
  month is heavier than usual.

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
  `totalsByType` adds them up per transaction type, and `monthChange` puts a
month beside the one before it
- `lib/main.dart` UI
- `test/` unit tests for the service, the statement and the standing orders

## Notes

This is a learning project, not a real banking client. There is no
authentication or backend.
