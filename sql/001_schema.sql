-- PaperTrail — Espira: initial schema.
-- Four tables, one per document type. Each "Emeses"/"Rebudes" row is a single
-- expedient that accumulates fields as it moves through its swimlane phase
-- (proforma -> factura -> cobrament/payment) rather than creating new rows.
-- "ref_banc" is a free-text bank movement reference, filled in by hand; the
-- same value can be repeated across several rows if one movement pays/settles
-- several of them. No separate bank-reconciliation tables by design.
--
-- All four tables share a single "registre" id sequence: the id is not
-- per-table but one continuous counter across every movement (Emeses,
-- Rebudes, Nòmines, Tributs), so a given id found on a bank statement maps
-- unambiguously to exactly one document trail regardless of which table it
-- lives in. Periodically all rows get renumbered chronologically (oldest
-- available date = lowest id) once new documents have been entered.

CREATE SEQUENCE IF NOT EXISTS registre_id_seq;

CREATE TABLE IF NOT EXISTS factures_emeses (
  id              INTEGER PRIMARY KEY DEFAULT nextval('registre_id_seq'),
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
  id              INTEGER PRIMARY KEY DEFAULT nextval('registre_id_seq'),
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
  id            INTEGER PRIMARY KEY DEFAULT nextval('registre_id_seq'),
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
  id            INTEGER PRIMARY KEY DEFAULT nextval('registre_id_seq'),
  organisme     TEXT NOT NULL DEFAULT 'Hisenda', -- Hisenda (AEAT) | TGSS
  concepte      TEXT NOT NULL,     -- e.g. 'Model 111', 'IVA Q4', 'Cotitzacions'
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
