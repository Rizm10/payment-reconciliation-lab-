-- Aggregate only usable bank credits visible on the selected cutoff.
-- Invalid entries are retained separately in 03_bank_compare.sql.
SELECT provider_ref, currency, SUM(actual_pence) AS received_pence,
       COUNT(*) AS bank_count, MAX(booking_date) AS last_booking_date
FROM bank
WHERE booking_date <= '2026-12-10'
  AND booking_date IS NOT NULL AND date(booking_date,'+0 days') = booking_date
  AND typeof(actual_pence) = 'integer'
  AND currency IS NOT NULL AND length(trim(currency)) = 3
  AND provider_ref IS NOT NULL AND TRIM(provider_ref) <> ''
GROUP BY provider_ref, currency;
