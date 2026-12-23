-- Align ledger and provider records; keep original values and identify invalid data.
-- Future ledger entries must not leak into an earlier reconciliation snapshot.
WITH keys AS (
  SELECT ledger_id FROM ledger
  UNION
  SELECT ledger_id FROM provider
)
SELECT k.ledger_id, p.provider_ref, l.created_date, p.settlement_due,
       p.provider_status, l.expected_pence AS ledger_pence,
       p.expected_pence AS provider_pence, l.currency AS ledger_currency,
       p.currency AS provider_currency,
       CASE
         WHEN l.ledger_id IS NULL THEN 'provider_only'
         WHEN l.created_date IS NULL OR date(l.created_date,'+0 days') IS NULL OR date(l.created_date,'+0 days') <> l.created_date THEN 'invalid_created_date'
         WHEN p.ledger_id IS NULL THEN 'ledger_only'
         WHEN p.provider_ref IS NULL OR TRIM(p.provider_ref) = '' THEN 'missing_provider_ref'
         WHEN p.settlement_due IS NULL OR date(p.settlement_due,'+0 days') IS NULL OR date(p.settlement_due,'+0 days') <> p.settlement_due THEN 'invalid_settlement_due'
         WHEN typeof(l.expected_pence) <> 'integer' OR typeof(p.expected_pence) <> 'integer' OR l.expected_pence <= 0 OR p.expected_pence <= 0 THEN 'invalid_expected_amount'
         WHEN l.currency IS NULL OR p.currency IS NULL OR length(trim(l.currency)) <> 3 OR length(trim(p.currency)) <> 3 THEN 'invalid_currency'
         WHEN l.currency <> p.currency THEN 'currency_mismatch'
         WHEN l.expected_pence <> p.expected_pence THEN 'amount_mismatch'
         ELSE 'agree'
       END AS upstream_check
FROM keys k
LEFT JOIN ledger l ON k.ledger_id=l.ledger_id
LEFT JOIN provider p ON k.ledger_id=p.ledger_id
WHERE l.ledger_id IS NULL OR l.created_date IS NULL
   OR date(l.created_date,'+0 days') IS NULL OR date(l.created_date,'+0 days') <> l.created_date
   OR l.created_date <= '2026-12-10';
