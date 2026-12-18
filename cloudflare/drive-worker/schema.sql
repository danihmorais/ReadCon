CREATE TABLE IF NOT EXISTS sessions (
  id TEXT PRIMARY KEY,
  ciphertext TEXT NOT NULL,
  expires INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS sessions_expiry ON sessions(expires);
