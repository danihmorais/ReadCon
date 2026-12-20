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
