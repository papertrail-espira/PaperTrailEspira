-- PaperTrail: "other" records (internal transfers between Espira's own accounts,
-- and similar movements with no invoice behind them). They take their number from
-- the same registre_id_seq as invoices, taxes and payroll, so every bank movement
-- can carry a record number. No module of their own: they show in the bank lists,
-- in "All records by number", and can be chosen when linking a movement.
-- Run once in the Neon SQL Editor.
CREATE TABLE IF NOT EXISTS altres_registres (
  id          INTEGER PRIMARY KEY DEFAULT nextval('registre_id_seq'),
  tipus       TEXT NOT NULL DEFAULT 'Internal transfer',
  concepte    TEXT,
  data        DATE,
  notes       TEXT,
  created_at  TIMESTAMPTZ DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON altres_registres TO authenticated;
