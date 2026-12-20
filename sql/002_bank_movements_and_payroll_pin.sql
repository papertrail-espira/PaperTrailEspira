-- PaperTrail — Espira: "what is pending" redesign (2026-12-20).
--
-- 1. Bank movements become their own table. Each movement carries the
--    record number (registre_id) of the document trail it pays or collects.
--    Several movements may share one number (partial payments, a separate
--    bank-fee document). registre_id NULL = movement not identified yet.
--    Payment status of every record is now derived from these movements;
--    the old per-record payment columns (data_cobrament, import_cobrat,
--    data_payment, import_pagat, estat, data_pagament, ref_banc) are no
--    longer used by the app but are kept so no data is lost.
-- 2. Existing payment info is copied into movements once (bank left empty,
--    to be set by hand).
-- 3. Payroll is locked behind a PIN at database level: the nomines table is
--    no longer readable or writable directly; only through functions that
--    check the PIN. A view exposes just the ids so bank movements linked to
--    payroll can still be recognised as "Payroll".
--
-- Run once in the Neon SQL Editor (project PaperTrail-Espira).
-- BEFORE running: replace CHANGE-THIS-PIN at the bottom with the PIN you want.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ── 1. Bank movements ──────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS moviments_banc (
  id           SERIAL PRIMARY KEY,
  banc         TEXT,                         -- Bankinter | Santander | Wise
  data         DATE,
  descripcio   TEXT,
  import       NUMERIC NOT NULL DEFAULT 0,   -- signed: + money in, - money out
  divisa       TEXT DEFAULT 'EUR',
  registre_id  INTEGER,                      -- record number it belongs to
  es_comissio  BOOLEAN NOT NULL DEFAULT false, -- bank fee: not counted as payment
  document     TEXT,                         -- file name in Drive
  notes        TEXT,
  created_at   TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX IF NOT EXISTS moviments_banc_registre_idx ON moviments_banc (registre_id);

GRANT SELECT, INSERT, UPDATE, DELETE ON moviments_banc TO authenticated;
GRANT USAGE, SELECT ON SEQUENCE moviments_banc_id_seq TO authenticated;

-- ── 2. Copy existing payment info into movements (only once per record) ────
INSERT INTO moviments_banc (banc, data, descripcio, import, registre_id, notes)
SELECT NULL, e.data_cobrament, COALESCE('Ref ' || e.ref_banc, 'Collection'),
       COALESCE(e.import_cobrat, e.import_factura, e.import_proforma, 0), e.id,
       'Copied from the old record — set the bank'
FROM factures_emeses e
WHERE (e.import_cobrat IS NOT NULL OR e.data_cobrament IS NOT NULL OR e.fase = 'cobrament')
  AND NOT EXISTS (SELECT 1 FROM moviments_banc m WHERE m.registre_id = e.id);

INSERT INTO moviments_banc (banc, data, descripcio, import, registre_id, notes)
SELECT NULL, r.data_payment, COALESCE('Ref ' || r.ref_banc, 'Payment'),
       -COALESCE(r.import_pagat, r.import_factura, r.import_proforma, 0), r.id,
       'Copied from the old record — set the bank'
FROM factures_rebudes r
WHERE (r.import_pagat IS NOT NULL OR r.data_payment IS NOT NULL OR r.fase = 'payment')
  AND NOT EXISTS (SELECT 1 FROM moviments_banc m WHERE m.registre_id = r.id);

INSERT INTO moviments_banc (banc, data, descripcio, import, registre_id, notes)
SELECT NULL, n.data_pagament, COALESCE('Ref ' || n.ref_banc, 'Payroll payment'),
       -COALESCE(n.import_net, 0), n.id,
       'Copied from the old record — set the bank'
FROM nomines n
WHERE n.estat = 'pagat'
  AND NOT EXISTS (SELECT 1 FROM moviments_banc m WHERE m.registre_id = n.id);

INSERT INTO moviments_banc (banc, data, descripcio, import, registre_id, notes)
SELECT NULL, t.data_pagament, COALESCE('Ref ' || t.ref_banc, 'Tax payment'),
       -COALESCE(t.import, 0), t.id,
       'Copied from the old record — set the bank'
FROM tributs t
WHERE t.estat = 'pagat'
  AND NOT EXISTS (SELECT 1 FROM moviments_banc m WHERE m.registre_id = t.id);

-- ── 3. Payroll behind a PIN ────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS app_pins (
  nom       TEXT PRIMARY KEY,
  pin_hash  TEXT NOT NULL
);
REVOKE ALL ON app_pins FROM PUBLIC;
REVOKE ALL ON app_pins FROM authenticated;

REVOKE ALL ON nomines FROM authenticated;

CREATE OR REPLACE VIEW nomines_ids AS SELECT id FROM nomines;
GRANT SELECT ON nomines_ids TO authenticated;

CREATE OR REPLACE FUNCTION payroll_check(p_pin TEXT) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF p_pin IS NULL OR NOT EXISTS (
    SELECT 1 FROM app_pins WHERE nom = 'payroll' AND pin_hash = crypt(p_pin, pin_hash)
  ) THEN
    RAISE EXCEPTION 'Wrong PIN';
  END IF;
END $$;
REVOKE ALL ON FUNCTION payroll_check(TEXT) FROM PUBLIC;

CREATE OR REPLACE FUNCTION payroll_list(p_pin TEXT) RETURNS SETOF nomines
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  PERFORM payroll_check(p_pin);
  RETURN QUERY SELECT * FROM nomines ORDER BY id DESC;
END $$;

CREATE OR REPLACE FUNCTION payroll_save(p_pin TEXT, p_id INTEGER, p_data JSONB) RETURNS nomines
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE r nomines;
BEGIN
  PERFORM payroll_check(p_pin);
  IF p_id IS NULL THEN
    INSERT INTO nomines (treballador, periode, import_brut, import_net, notes)
    VALUES (p_data->>'treballador', NULLIF(p_data->>'periode',''),
            NULLIF(p_data->>'import_brut','')::NUMERIC, NULLIF(p_data->>'import_net','')::NUMERIC,
            NULLIF(p_data->>'notes',''))
    RETURNING * INTO r;
  ELSE
    UPDATE nomines SET
      treballador = p_data->>'treballador',
      periode     = NULLIF(p_data->>'periode',''),
      import_brut = NULLIF(p_data->>'import_brut','')::NUMERIC,
      import_net  = NULLIF(p_data->>'import_net','')::NUMERIC,
      notes       = NULLIF(p_data->>'notes','')
    WHERE id = p_id
    RETURNING * INTO r;
  END IF;
  RETURN r;
END $$;

CREATE OR REPLACE FUNCTION payroll_delete(p_pin TEXT, p_id INTEGER) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  PERFORM payroll_check(p_pin);
  DELETE FROM nomines WHERE id = p_id;
END $$;

GRANT EXECUTE ON FUNCTION payroll_list(TEXT), payroll_save(TEXT, INTEGER, JSONB), payroll_delete(TEXT, INTEGER) TO authenticated;

-- Set (or change) the payroll PIN. Use 6 digits or more.
INSERT INTO app_pins (nom, pin_hash) VALUES ('payroll', crypt('CHANGE-THIS-PIN', gen_salt('bf')))
ON CONFLICT (nom) DO UPDATE SET pin_hash = EXCLUDED.pin_hash;

NOTIFY pgrst, 'reload schema';
