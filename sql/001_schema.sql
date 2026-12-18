-- PaperTrail — Espira: initial schema.
-- Four tables, one per document type. Each "Emeses"/"Rebudes" row is a single
-- expedient that accumulates fields as it moves through its swimlane phase
-- (proforma -> factura -> cobrament/payment) rather than creating new rows.
-- "ref_banc" is a free-text bank movement reference, filled in by hand; the
-- same value can be repeated across several rows if one movement pays/settles
-- several of them. No separate bank-reconciliation tables by design.

CREATE TABLE IF NOT EXISTS factures_emeses (
  id              SERIAL PRIMARY KEY,
  client          TEXT NOT NULL,
  descripcio      TEXT,
  fase            TEXT NOT NULL DEFAULT 'proforma', -- proforma | factura | cobrament
  data_proforma   DATE,
  num_proforma    TEXT,
  import_proforma NUMERIC,
  data_factura    DATE,
  num_factura     TEXT,
  import_factura  NUMERIC,
  divisa          TEXT DEFAULT 'EUR',
  data_cobrament  DATE,
  import_cobrat   NUMERIC,
  ref_banc        TEXT,
  notes           TEXT,
  created_at      TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS factures_rebudes (
  id              SERIAL PRIMARY KEY,
  proveidor       TEXT NOT NULL,
  descripcio      TEXT,
  fase            TEXT NOT NULL DEFAULT 'proforma', -- proforma | factura | payment
  data_proforma   DATE,
  num_proforma    TEXT,
  import_proforma NUMERIC,
  data_factura    DATE,
  num_factura     TEXT,
  import_factura  NUMERIC,
  divisa          TEXT DEFAULT 'EUR',
  data_payment    DATE,
  import_pagat    NUMERIC,
  ref_banc        TEXT,
  notes           TEXT,
  created_at      TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS nomines (
  id            SERIAL PRIMARY KEY,
  treballador   TEXT NOT NULL,
  periode       TEXT,              -- e.g. '2026-12'
  import_brut   NUMERIC,
  import_net    NUMERIC,
  estat         TEXT NOT NULL DEFAULT 'pendent', -- pendent | pagat
  data_pagament DATE,
  ref_banc      TEXT,
  notes         TEXT,
  created_at    TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS tributs (
  id            SERIAL PRIMARY KEY,
  concepte      TEXT NOT NULL,     -- e.g. 'Model 111', 'IVA Q4'
  periode       TEXT,
  import        NUMERIC,
  estat         TEXT NOT NULL DEFAULT 'pendent', -- pendent | pagat
  data_pagament DATE,
  ref_banc      TEXT,
  notes         TEXT,
  created_at    TIMESTAMPTZ DEFAULT now()
);

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  factures_emeses, factures_rebudes, nomines, tributs
  TO authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;
