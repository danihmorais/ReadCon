CREATE TABLE IF NOT EXISTS subscriptions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  fid TEXT NOT NULL UNIQUE,
  owner TEXT NOT NULL,
  updated INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS subscriptions_updated ON subscriptions(updated);
CREATE TABLE IF NOT EXISTS deliveries (
  run TEXT PRIMARY KEY,
  cursor INTEGER NOT NULL,
  ceiling INTEGER NOT NULL,
  created INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS study_schedules (
  fid TEXT PRIMARY KEY REFERENCES subscriptions(fid) ON DELETE CASCADE,
  bulletin INTEGER NOT NULL,
  settings TEXT NOT NULL,
  next_due INTEGER NOT NULL,
  revision TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS study_due ON study_schedules(next_due);
