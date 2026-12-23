-- Step 2: align the internal ledger with provider records without hiding orphans.
-- The full union of ledger IDs preserves both unmatched sides;
-- both recorded amounts are retained rather than silently choosing one.
WITH keys AS (
  SELECT ledger_id FROM ledger
  UNION
  SELECT ledger_id FROM provider
)
SELECT k.ledger_id,
       p.provider_ref,
       l.created_date,
       p.settlement_due,
       p.provider_status,
       l.expected_pence AS ledger_pence,
       p.expected_pence AS provider_pence,
       l.currency AS ledger_currency,
       p.currency AS provider_currency,
       CASE
         WHEN l.ledger_id IS NULL THEN 'provider_only'
         WHEN p.ledger_id IS NULL THEN 'ledger_only'
         WHEN p.provider_ref IS NULL OR TRIM(p.provider_ref) = '' THEN 'missing_provider_ref'
         WHEN l.currency <> p.currency THEN 'currency_mismatch'
         WHEN l.expected_pence <> p.expected_pence THEN 'amount_mismatch'
         ELSE 'agree'
       END AS upstream_check
FROM keys k
LEFT JOIN ledger l ON k.ledger_id=l.ledger_id
LEFT JOIN provider p ON k.ledger_id=p.ledger_id;
