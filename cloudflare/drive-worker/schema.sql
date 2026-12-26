CREATE TABLE IF NOT EXISTS sessions (
  id TEXT PRIMARY KEY,
  ciphertext TEXT NOT NULL,
  expires INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS sessions_expiry ON sessions(expires);

CREATE TABLE IF NOT EXISTS ratings (
  voter TEXT PRIMARY KEY NOT NULL,
  stars INTEGER NOT NULL CHECK (typeof(stars) = 'integer' AND stars BETWEEN 1 AND 5)
) WITHOUT ROWID;

-- Existing sessions remain valid. D1 removes the indexes on disconnect or expiry.
CREATE TABLE IF NOT EXISTS google_grants (
  session_id TEXT PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE,
  account TEXT,
  token_prefix TEXT NOT NULL,
  token_hash TEXT NOT NULL,
  created INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS google_subject ON google_grants(account);
CREATE INDEX IF NOT EXISTS google_prefix ON google_grants(token_prefix);
CREATE INDEX IF NOT EXISTS google_token ON google_grants(token_hash);

CREATE TABLE IF NOT EXISTS risc_receipts (
  event_id TEXT PRIMARY KEY,
  verification TEXT,
  received INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS risc_expiry ON risc_receipts(received);
