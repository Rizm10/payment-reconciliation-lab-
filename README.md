# Payment Reconciliation Lab

**Where did the money go?** An interactive three-way reconciliation simulation built with SQLite, Python verification and a browser dashboard. All transactions are synthetic; no customer or commercial records are used.

## Try the lab

[Open the interactive dashboard](https://rizm10.github.io/payment-reconciliation-lab-/). Open `index.html` through a static web server to run locally. Locally: `python -m http.server 8000` from this directory, then `http://localhost:8000`. The browser downloads version-pinned [sql.js](https://github.com/sql-js/sql.js) (SQLite compiled to WebAssembly) and executes the four SQL views directly. All data processing stays in your browser. No account or backend is required.

- Reset to the original 1,000-payment benchmark.
- Generate 100–5,000 simulated payments with adjustable issue rate; change the reconciliation date to observe upcoming receipts become visible.
- Add or remove custom payments, with an explicit transaction creation date, partial, split, duplicate, blank or unknown reference scenarios.
- Inspect SQL-generated exceptions, compare expected with received amounts and review a reason-specific suggested investigation action.

## Verified benchmark
As at 10 December 2026, the deterministic dataset includes 1,000 expected settlements, 989 actual bank rows, and 1,006 total reference groups. 951 matched, 15 not due, and 40 require investigation. Checking due dates avoided 15 unnecessary alerts compared with flagging every unmatched/differing reference. The 40 include 12 overdue missing, 10 potential duplicates, 7 other overpayments, 6 unknown bank credits and 5 underpayments.

All 1,006 reference classifications matched the planted synthetic labels and all recorded amounts reconciled to the test oracle; 10 timing fixtures, 9 independent data-integrity edge classifications and 10 additional audit regressions also passed. The test labels are used only for validation, not detection. These are controlled synthetic scenarios, not real-world performance claims or actual financial losses.

## Reproduce
Python 3 standard library only:

```bash
python run_checks.py
python verify_labels.py
python verify_timing.py
python verify_data_quality.py
python verify_audit.py
```

`sql/` contains the exact queries the web demo executes: aggregate bank rows, align ledger with provider, compare expected against bank totals, and classify as of a cutoff. `data/` has synthetic CSV inputs and separate planted test labels. `result/` contains the frozen benchmark outputs, not the dynamic simulation results. `engine.js` generates new cases and runs the queries; `app.js` renders SQL query results. Currency is GBP in the baseline; integrity tests verify wrong-currency amounts are kept separate.

The demo uses a simplified model. Possible duplicate or mismatched payments require manual investigation, never automatic refunds. Approved date extensions are represented by revised settlement dates in tests; a production system requires authorization history, secure access, currency and payment-method handling, source-specific SLA rules and audit logs. The extra scenarios, including payment generation, are for education and not financial advice.

## Audit and cutoff limitations

A follow-up audit exposed two weaknesses: expected transactions created after the cutoff could leak into earlier views, and missing dates/amounts could be classified as monetary exceptions. Regression tests now verify that future ledger records stay out of the historical snapshot, unusable bank/ledger/provider data is routed to review without inventing a financial classification, and raw bank rows remain accounted for. The same benchmark results are preserved. A truly historical provider snapshot would require timestamped source records and versioned settlement deadlines; our simplified provider data uses the associated ledger creation date when one exists. Provider-only or unknown-date data is retained for review, not treated as a known historical obligation. The app does not model contractual fees, refunds, or chargebacks separately; underpayments or netted credits require investigation. Suggested actions are guidance, not an assigned or completed case-management workflow.
