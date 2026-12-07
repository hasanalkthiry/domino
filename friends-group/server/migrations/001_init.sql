-- قروب الأصدقاء: المخطط الأولي (PostgreSQL / Neon)
CREATE TABLE IF NOT EXISTS users (
  id            TEXT PRIMARY KEY,
  google_sub    TEXT UNIQUE,
  email         TEXT UNIQUE,
  player_tag    TEXT UNIQUE NOT NULL,           -- معرف لاعب فريد قابل للبحث
  display_name  TEXT NOT NULL,
  avatar_url    TEXT,
  role          TEXT NOT NULL DEFAULT 'USER',   -- USER | ADMIN
  banned        BOOLEAN NOT NULL DEFAULT FALSE,
  last_seen_at  TIMESTAMPTZ,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS sessions (
  token_hash  TEXT PRIMARY KEY,
  user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at  TIMESTAMPTZ NOT NULL
);
CREATE TABLE IF NOT EXISTS auth_flows (            -- تدفق Google عبر المتصفح مع استطلاع التطبيق
  state       TEXT PRIMARY KEY,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  token       TEXT,                                 -- يُسلَّم مرة واحدة ثم يُمسح
  error       TEXT
);
CREATE TABLE IF NOT EXISTS friendships (
  requester   TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  addressee   TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status      TEXT NOT NULL DEFAULT 'PENDING',     -- PENDING | ACCEPTED
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (requester, addressee)
);
CREATE TABLE IF NOT EXISTS blocks (
  blocker TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  blocked TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker, blocked)
);
CREATE TABLE IF NOT EXISTS reports (
  id BIGSERIAL PRIMARY KEY,
  reporter TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  target   TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reason   TEXT NOT NULL,
  details  TEXT,
  status   TEXT NOT NULL DEFAULT 'OPEN',           -- OPEN | RESOLVED
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS chat_messages (
  id BIGSERIAL PRIMARY KEY,
  scope TEXT NOT NULL,                              -- ROOM | DM
  room_code TEXT,
  dm_pair TEXT,                                     -- "idA|idB" مرتّبة
  sender TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  kind TEXT NOT NULL DEFAULT 'TEXT',                -- TEXT | QUICK | EMOJI
  body TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS chat_dm_idx ON chat_messages (dm_pair, id);
CREATE TABLE IF NOT EXISTS matches (
  id TEXT PRIMARY KEY,
  room_code TEXT NOT NULL,
  mode TEXT NOT NULL,
  layout TEXT NOT NULL DEFAULT 'FFA',               -- 1v1 | 2v2 | 1v3 | friends
  started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  ended_at TIMESTAMPTZ,
  winner_id TEXT,
  win_reason TEXT,
  result JSONB
);
CREATE TABLE IF NOT EXISTS match_players (
  match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL,
  seat INT NOT NULL,
  final_score INT, pips_left INT, result TEXT,
  PRIMARY KEY (match_id, user_id)
);
CREATE TABLE IF NOT EXISTS player_stats (
  user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  xp INT NOT NULL DEFAULT 0, level INT NOT NULL DEFAULT 1,
  matches_played INT NOT NULL DEFAULT 0, wins INT NOT NULL DEFAULT 0, losses INT NOT NULL DEFAULT 0,
  win_streak INT NOT NULL DEFAULT 0, best_win_streak INT NOT NULL DEFAULT 0,
  total_points INT NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS match_snapshots (
  match_id TEXT PRIMARY KEY,
  json TEXT NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS server_logs (
  id BIGSERIAL PRIMARY KEY,
  ts TIMESTAMPTZ NOT NULL DEFAULT now(),
  level TEXT NOT NULL,
  event TEXT NOT NULL,
  user_id TEXT,
  data JSONB
);
CREATE INDEX IF NOT EXISTS logs_ts_idx ON server_logs (ts DESC);
