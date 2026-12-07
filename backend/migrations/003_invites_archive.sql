-- FORMA v3: الانضمام بدعوة من الكابتن + وضع الأرشيف بعد انتهاء الاشتراك
BEGIN;

-- is_active = false  → المدرب أنهى الاشتراك
-- access_ends_on      → تاريخ انتهاء تلقائي (اختياري)
ALTER TABLE trainee_profiles
  ADD COLUMN access_ends_on date,
  ADD COLUMN ended_at       timestamptz;

CREATE TABLE invites (
  code         text PRIMARY KEY,
  coach_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  access_days  int  CHECK (access_days BETWEEN 1 AND 730),   -- NULL = مفتوح
  created_at   timestamptz NOT NULL DEFAULT now(),
  expires_at   timestamptz NOT NULL,                         -- صلاحية الكود نفسه
  used_by      uuid REFERENCES users(id) ON DELETE SET NULL,
  used_at      timestamptz
);
CREATE INDEX ix_invites_coach ON invites (coach_id, created_at DESC);

COMMIT;
