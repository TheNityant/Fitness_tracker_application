-- Preserve each existing membership; memberships remains the selected-circle pointer.
CREATE TABLE circle_memberships (
  profile_id VARCHAR(36) NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  crew_id VARCHAR(36) NOT NULL REFERENCES crews(id) ON DELETE CASCADE,
  voice_issued_at BIGINT NOT NULL DEFAULT 0,
  share_updates BOOLEAN NOT NULL DEFAULT TRUE,
  PRIMARY KEY (profile_id,crew_id)
);
INSERT INTO circle_memberships(profile_id,crew_id) SELECT profile_id,crew_id FROM memberships WHERE crew_id IS NOT NULL;
CREATE INDEX circle_members ON circle_memberships(crew_id);
ALTER TABLE crew_messages ADD COLUMN image TEXT NOT NULL DEFAULT '';
ALTER TABLE crew_messages ADD COLUMN ai_persona VARCHAR(8) NOT NULL DEFAULT '';
ALTER TABLE crew_messages ADD COLUMN ai_reply TEXT NOT NULL DEFAULT '';
ALTER TABLE companion_messages ADD COLUMN image TEXT NOT NULL DEFAULT '';
ALTER TABLE crew_messages ALTER COLUMN body SET DATA TYPE VARCHAR(12000);
