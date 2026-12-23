-- Step 1: aggregate bank entries by reference before reconciliation.
-- All amounts are integer GBP pence. Take only entries visible by cutoff.
SELECT provider_ref,
       currency,
       SUM(actual_pence) AS received_pence,
       COUNT(*) AS bank_count,
       MAX(booking_date) AS last_booking_date
FROM bank
WHERE booking_date <= '2026-12-10'
  AND provider_ref IS NOT NULL
  AND TRIM(provider_ref) <> ''
GROUP BY provider_ref, currency;
