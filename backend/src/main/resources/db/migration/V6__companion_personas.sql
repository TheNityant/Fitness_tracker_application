CREATE TABLE companion_conversations (
  conversation_id VARCHAR(80) PRIMARY KEY,
  profile_id VARCHAR(36) NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  persona VARCHAR(10) NOT NULL,
  enabled BOOLEAN NOT NULL DEFAULT FALSE,
  voice_issued_at BIGINT NOT NULL DEFAULT 0,
  UNIQUE(profile_id,persona)
);
CREATE TABLE companion_messages (
  id VARCHAR(80) NOT NULL,
  conversation_id VARCHAR(80) NOT NULL REFERENCES companion_conversations(conversation_id) ON DELETE CASCADE,
  question VARCHAR(2000) NOT NULL,
  answer TEXT NOT NULL,
  created_at VARCHAR(35) NOT NULL,
  source VARCHAR(10) NOT NULL DEFAULT 'text',
  PRIMARY KEY(conversation_id,id)
);
INSERT INTO companion_conversations(conversation_id,profile_id,persona,enabled)
  SELECT profile_id || ':move',profile_id,'move',enabled FROM companion_preferences;
INSERT INTO companion_messages(id,conversation_id,question,answer,created_at)
  SELECT id,profile_id || ':move',question,answer,created_at FROM companion_turns;
DROP TABLE companion_turns;
DROP TABLE companion_preferences;
