CREATE TABLE profiles (
  id VARCHAR(36) PRIMARY KEY,
  token_hash VARCHAR(64) NOT NULL UNIQUE,
  name VARCHAR(40) NOT NULL,
  goal INTEGER NOT NULL CHECK (goal BETWEEN 1 AND 7),
  minutes INTEGER NOT NULL CHECK (minutes BETWEEN 2 AND 60),
  kind VARCHAR(20) NOT NULL,
  zone VARCHAR(80) NOT NULL,
  created_at VARCHAR(35) NOT NULL
);
CREATE TABLE activities (
  id VARCHAR(36) PRIMARY KEY,
  profile_id VARCHAR(36) NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  client_id VARCHAR(80) NOT NULL,
  kind VARCHAR(20) NOT NULL,
  minutes INTEGER NOT NULL CHECK (minutes BETWEEN 1 AND 180),
  local_date VARCHAR(10) NOT NULL,
  reflection TEXT NOT NULL,
  source VARCHAR(20) NOT NULL,
  created_at VARCHAR(35) NOT NULL,
  UNIQUE(profile_id, client_id)
);
CREATE INDEX activity_history ON activities(profile_id, local_date);
CREATE TABLE crews (
  id VARCHAR(36) PRIMARY KEY,
  name VARCHAR(40) NOT NULL,
  invite_code VARCHAR(12) NOT NULL UNIQUE,
  zone VARCHAR(80) NOT NULL
);
CREATE TABLE memberships (
  profile_id VARCHAR(36) PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
  crew_id VARCHAR(36) REFERENCES crews(id) ON DELETE SET NULL
);
CREATE INDEX crew_members ON memberships(crew_id);
CREATE TABLE cheers (
  profile_id VARCHAR(36) NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  activity_id VARCHAR(36) NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
  PRIMARY KEY(profile_id, activity_id)
);
