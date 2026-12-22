-- PaperTrail — Espira: foreign-currency invoices (2026-12-22).
-- 1. Invoices: tipus_canvi = exchange rate of the invoice day, as "1 EUR = x <currency>"
--    (ECB reference rate). EUR value of the invoice = amount / tipus_canvi.
-- 2. Bank movements: import is always in the account's own currency (BKT EUR → EUR).
--    import_divisa = the same movement in the invoice's currency, when it differs
--    (e.g. 66,000 USD collected as 55,328.66 EUR). Collections/payments of a USD
--    invoice are then compared in USD, so the record is not shown as "partly paid"
--    because of the conversion.
-- Run once in the Neon SQL Editor (project PaperTrail-Espira).
ALTER TABLE factures_emeses  ADD COLUMN IF NOT EXISTS tipus_canvi NUMERIC;
ALTER TABLE factures_rebudes ADD COLUMN IF NOT EXISTS tipus_canvi NUMERIC;
ALTER TABLE moviments_banc   ADD COLUMN IF NOT EXISTS import_divisa NUMERIC;
NOTIFY pgrst, 'reload schema';
