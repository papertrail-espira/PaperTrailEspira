-- PaperTrail — Espira: declaration date for received invoices (2026-12-20).
-- A late or forgotten received invoice keeps its real invoice date, but can be
-- declared in a later quarter: data_declaracio = first day of that quarter.
-- Empty = declared with the invoice date. The "Invoices for the gestoria" list
-- picks received invoices by COALESCE(data_declaracio, data_factura).
-- Run once in the Neon SQL Editor (project PaperTrail-Espira).
ALTER TABLE factures_rebudes ADD COLUMN IF NOT EXISTS data_declaracio DATE;
