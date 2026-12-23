-- Step 4: classify the comparisons as of the inclusive reconciliation date.
-- A duplicate is a candidate, not an automatic refund or confirmed loss.
SELECT *,
 CASE
  WHEN upstream_check <> 'agree' THEN 'upstream_exception'
  WHEN source_bank_row_id IS NOT NULL THEN 'missing_bank_reference'
  WHEN provider_pence IS NULL AND EXISTS (SELECT 1 FROM expected e WHERE e.provider_ref = comparison.provider_ref AND e.provider_currency <> comparison.currency) THEN 'bank_currency_mismatch'
  WHEN provider_pence IS NULL THEN 'unmatched_bank_credit'
  WHEN outstanding_pence = 0 THEN 'matched'
  WHEN outstanding_pence < 0 AND bank_count > 1 THEN 'possible_duplicate_or_overpayment'
  WHEN outstanding_pence < 0 THEN 'overpaid'
  WHEN settlement_due >= '2026-12-10' AND bank_count = 0 THEN 'pending'
  WHEN settlement_due >= '2026-12-10' THEN 'partial_pending'
  WHEN bank_count = 0 THEN 'overdue_missing'
  ELSE 'underpaid'
 END AS classification,
 CASE WHEN outstanding_pence = 0 AND last_booking_date > settlement_due THEN 1 ELSE 0 END AS settled_late
FROM comparison;
