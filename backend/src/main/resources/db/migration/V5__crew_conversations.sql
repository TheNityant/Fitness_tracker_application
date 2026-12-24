CREATE TABLE crew_invites (
  code VARCHAR(12) PRIMARY KEY,
  crew_id VARCHAR(36) NOT NULL REFERENCES crews(id) ON DELETE CASCADE,
  claimed_by VARCHAR(36) REFERENCES profiles(id) ON DELETE SET NULL,
  consumed BOOLEAN NOT NULL DEFAULT FALSE
);
INSERT INTO crew_invites(code,crew_id) SELECT invite_code,id FROM crews;
CREATE TABLE crew_messages (
  id VARCHAR(80) PRIMARY KEY,
  crew_id VARCHAR(36) NOT NULL REFERENCES crews(id) ON DELETE CASCADE,
  author_id VARCHAR(36) NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  body VARCHAR(2000) NOT NULL,
  created_at VARCHAR(35) NOT NULL
);
CREATE INDEX crew_message_history ON crew_messages(crew_id,created_at);
