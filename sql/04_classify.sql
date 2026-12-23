-- Classify at the cut-off and give an analyst a suggested next action.
WITH decisions AS (
 SELECT *, CASE
  WHEN upstream_check = 'invalid_bank_data' THEN 'bank_data_exception'
  WHEN upstream_check <> 'agree' THEN 'upstream_exception'
  WHEN source_bank_row_id IS NOT NULL THEN 'missing_bank_reference'
  WHEN provider_pence IS NULL AND EXISTS (SELECT 1 FROM expected e WHERE e.provider_ref = comparison.provider_ref AND e.provider_currency <> comparison.currency) THEN 'bank_currency_mismatch'
  WHEN provider_pence IS NULL THEN 'unmatched_bank_credit'
  WHEN EXISTS (SELECT 1 FROM comparison b WHERE b.provider_ref=comparison.provider_ref AND b.upstream_check='invalid_bank_data' AND (b.currency=comparison.currency OR b.currency IS NULL)) THEN 'bank_data_exception'
  WHEN outstanding_pence = 0 THEN 'matched'
  WHEN outstanding_pence < 0 AND bank_count > 1 THEN 'possible_duplicate_or_overpayment'
  WHEN outstanding_pence < 0 THEN 'overpaid'
  WHEN settlement_due >= '2026-12-10' AND bank_count = 0 THEN 'pending'
  WHEN settlement_due >= '2026-12-10' THEN 'partial_pending'
  WHEN bank_count = 0 THEN 'overdue_missing'
  ELSE 'underpaid'
 END AS classification,
 CASE WHEN outstanding_pence = 0 AND last_booking_date > settlement_due THEN 1 ELSE 0 END AS settled_late
 FROM comparison
)
SELECT *, CASE classification
 WHEN 'matched' THEN 'No outstanding balance; retain the audit trail.'
 WHEN 'pending' THEN 'Recheck after the expected settlement deadline.'
 WHEN 'partial_pending' THEN 'Monitor remaining balance until the deadline.'
 WHEN 'overdue_missing' THEN 'Check the provider payout report and bank trace; escalate if not found.'
 WHEN 'possible_duplicate_or_overpayment' THEN 'Compare individual bank entries and provider references; verify before refund.'
 WHEN 'overpaid' THEN 'Compare recorded amounts and adjustments; confirm before refund.'
 WHEN 'underpaid' THEN 'Check net settlement, agreed fees and adjustments against expected amount.'
 WHEN 'unmatched_bank_credit' THEN 'Identify the payer using bank details; do not automatically assign or refund.'
 WHEN 'missing_bank_reference' THEN 'Obtain the missing bank reference and investigate the payer.'
 WHEN 'bank_currency_mismatch' THEN 'Confirm currency and payment instructions; do not net across currencies.'
 WHEN 'upstream_exception' THEN 'Validate the ledger/provider source records and missing fields; reconcile again.'
 ELSE 'Quarantine incomplete bank data, verify the missing fields and rerun.'
 END AS next_action
FROM decisions;
