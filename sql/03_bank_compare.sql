-- Keep expected and bank-only reference/currency groups, plus raw data exceptions.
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
  LEFT JOIN expected e ON k.provider_ref=e.provider_ref AND k.currency IS e.provider_currency
  LEFT JOIN bank_agg b ON k.provider_ref=b.provider_ref AND k.currency=b.currency
), raw_bank AS (
 SELECT *, CASE WHEN booking_date IS NULL OR date(booking_date,'+0 days') IS NULL
                    OR date(booking_date,'+0 days') <> booking_date
                    OR typeof(actual_pence) <> 'integer' OR currency IS NULL
                    OR length(trim(currency)) <> 3 THEN 1 ELSE 0 END AS invalid_data
 FROM bank
 WHERE booking_date IS NULL OR date(booking_date,'+0 days') IS NULL
    OR date(booking_date,'+0 days') <> booking_date OR booking_date <= '2026-12-10'
)
SELECT *, CASE WHEN provider_pence IS NULL OR upstream_check <> 'agree' THEN NULL
              ELSE provider_pence-received_pence END AS outstanding_pence
FROM comparisons
UNION ALL
-- Expected rows without usable provider references cannot be joined to bank records.
SELECT provider_ref, ledger_currency, ledger_id, created_date,
       settlement_due, provider_status, ledger_pence, provider_pence, upstream_check,
       0, 0, NULL, NULL, NULL
FROM expected WHERE provider_ref IS NULL OR TRIM(provider_ref) = ''
UNION ALL
-- Preserve each rejected raw bank row; never collapse blank references together.
SELECT CASE WHEN TRIM(provider_ref) = '' THEN NULL ELSE provider_ref END, currency, NULL, NULL, NULL, NULL, NULL, NULL,
       CASE WHEN invalid_data=1 THEN 'invalid_bank_data' ELSE NULL END,
       CASE WHEN typeof(actual_pence)='integer' THEN actual_pence ELSE NULL END,
       1, booking_date, bank_row_id, NULL
FROM raw_bank
WHERE invalid_data=1 OR provider_ref IS NULL OR TRIM(provider_ref) = '';
