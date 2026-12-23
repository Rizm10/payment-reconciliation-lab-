-- Step 3: keep all expected entries and all bank-only groups.
WITH keys AS (
  SELECT provider_ref, provider_currency AS currency FROM expected
  WHERE provider_ref IS NOT NULL AND TRIM(provider_ref) <> ''
  UNION
  SELECT provider_ref, currency FROM bank_agg
), comparisons AS (
  SELECT k.provider_ref, k.currency, e.ledger_id, e.created_date,
         e.settlement_due, e.provider_status, e.ledger_pence,
         e.provider_pence, e.upstream_check,
         COALESCE(b.received_pence,0) AS received_pence,
         COALESCE(b.bank_count,0) AS bank_count,
         b.last_booking_date, NULL AS source_bank_row_id
  FROM keys k
  LEFT JOIN expected e ON k.provider_ref=e.provider_ref AND k.currency=e.provider_currency
  LEFT JOIN bank_agg b ON k.provider_ref=b.provider_ref AND k.currency=b.currency
)
SELECT *, CASE WHEN provider_pence IS NULL THEN NULL
              ELSE provider_pence-received_pence END AS outstanding_pence
FROM comparisons
UNION ALL
-- Ledger-only entries have no valid provider reference; preserve for investigation.
SELECT provider_ref, ledger_currency AS currency, ledger_id, created_date,
       settlement_due, provider_status, ledger_pence, provider_pence, upstream_check,
       0, 0, NULL, NULL, NULL
FROM expected WHERE provider_ref IS NULL OR TRIM(provider_ref) = ''
UNION ALL
-- Never merge unrelated bank rows just because their reference is absent.
SELECT NULL, currency, NULL, NULL, NULL, NULL, NULL, NULL, NULL,
       actual_pence, 1, booking_date, bank_row_id, NULL
FROM bank
WHERE booking_date <= '2026-12-10'
  AND (provider_ref IS NULL OR TRIM(provider_ref) = '');
