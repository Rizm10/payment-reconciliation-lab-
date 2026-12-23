# Input data dictionary

All records synthetic. Cutoff 2026-12-10, dates inclusive; all values integer GBP pence (divide by 100 only for display).
- ledger: unique ledger_id, order creation date, expected pence, currency.
- provider: one ledger_id and provider_ref per payment, expected settlement due date, source provider status, expected pence, currency.
- bank: unique bank_row_id; provider_ref may repeat for duplicates or may not exist in provider data; booking date, actual pence, currency.
- ground_truth: separate QA oracle only, one reference per expected or additional bank payment, planted class, expected/observed pence, bank minus expected. A pending case can have a nonzero time-limited difference without being a break. No production financial information.

Association should be by ledger_id internally and provider_ref to bank. Dates are not identifiers. Do not simply inner-join because absent records and unknown credits would vanish. Do not compare totals without checking duplicate rows and cutoff. Never claim a simulated discrepancy is a loss.
