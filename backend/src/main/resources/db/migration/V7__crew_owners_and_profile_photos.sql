ALTER TABLE profiles ADD COLUMN photo TEXT NOT NULL DEFAULT '';
ALTER TABLE crews ADD COLUMN owner_id VARCHAR(36) REFERENCES profiles(id) ON DELETE SET NULL;
-- Legacy crews had no creator record: assign their earliest current member.
UPDATE crews SET owner_id=(
  SELECT p.id FROM profiles p JOIN memberships m ON m.profile_id=p.id
  WHERE m.crew_id=crews.id ORDER BY p.created_at,p.id LIMIT 1
);
