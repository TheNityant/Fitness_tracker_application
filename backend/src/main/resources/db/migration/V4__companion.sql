CREATE TABLE companion_preferences (
  profile_id VARCHAR(36) PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
  enabled BOOLEAN NOT NULL DEFAULT FALSE
);
CREATE TABLE companion_turns (
  id VARCHAR(80) NOT NULL,
  profile_id VARCHAR(36) NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  question VARCHAR(2000) NOT NULL,
  answer TEXT NOT NULL,
  created_at VARCHAR(35) NOT NULL,
  PRIMARY KEY(profile_id,id)
);
