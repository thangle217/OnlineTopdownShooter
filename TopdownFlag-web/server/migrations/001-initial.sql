CREATE TABLE users (
  id TEXT PRIMARY KEY NOT NULL,
  email TEXT NOT NULL UNIQUE,
  display_name TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  created_at TEXT NOT NULL
) STRICT;

CREATE TABLE sessions (
  token_hash TEXT PRIMARY KEY NOT NULL,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TEXT NOT NULL,
  expires_at TEXT NOT NULL
) STRICT;

CREATE INDEX sessions_expiry ON sessions (expires_at);

CREATE TABLE matches (
  id TEXT PRIMARY KEY NOT NULL,
  user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  attempt_id TEXT NOT NULL,
  map_id TEXT NOT NULL,
  source TEXT NOT NULL CHECK (source IN ('sample', 'game')),
  status TEXT NOT NULL CHECK (status IN ('started', 'finished')),
  started_at TEXT NOT NULL,
  finished_at TEXT,
  blue_score INTEGER CHECK (blue_score >= 0),
  red_score INTEGER CHECK (red_score >= 0),
  duration_seconds INTEGER CHECK (duration_seconds >= 0),
  UNIQUE (user_id, attempt_id),
  CHECK (
    (status = 'started' AND finished_at IS NULL
      AND blue_score IS NULL AND red_score IS NULL AND duration_seconds IS NULL)
    OR
    (status = 'finished' AND finished_at IS NOT NULL
      AND blue_score IS NOT NULL AND red_score IS NOT NULL AND duration_seconds IS NOT NULL)
  )
) STRICT;

CREATE INDEX matches_history ON matches (user_id, status, finished_at DESC, id DESC);
