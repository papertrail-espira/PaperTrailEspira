-- PaperTrail: bank fees included in a bank movement (not a separate statement line).
-- import stays the amount on the statement; despeses = fees already inside it (positive, account currency).
ALTER TABLE moviments_banc ADD COLUMN IF NOT EXISTS despeses NUMERIC;
ALTER TABLE moviments_banc ADD COLUMN IF NOT EXISTS despeses_detall TEXT;
NOTIFY pgrst, 'reload schema';
