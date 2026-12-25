-- PaperTrail: who bears the bank fees included in a movement (despeses).
-- 'Espira' (default) or 'Supplier / customer'. When the other party bears them,
-- the whole statement line settles the invoice.
ALTER TABLE moviments_banc ADD COLUMN IF NOT EXISTS despeses_qui TEXT NOT NULL DEFAULT 'Espira';
NOTIFY pgrst, 'reload schema';
