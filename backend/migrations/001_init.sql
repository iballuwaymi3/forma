-- FORMA — initial PostgreSQL schema (v1)
-- Target: PostgreSQL 14+ . Run with: psql "$DATABASE_URL" -f 001_init.sql

BEGIN;

CREATE EXTENSION IF NOT EXISTS pgcrypto;  -- gen_random_uuid()

-- ───────────────────────── Enums ─────────────────────────
CREATE TYPE user_role        AS ENUM ('coach', 'trainee', 'admin');
CREATE TYPE gender           AS ENUM ('male', 'female');
CREATE TYPE readiness_source AS ENUM ('watch', 'questionnaire', 'manual');
CREATE TYPE photo_angle      AS ENUM ('front', 'side', 'back');
CREATE TYPE invoice_status   AS ENUM ('draft', 'issued', 'paid', 'void');
CREATE TYPE muscle_group     AS ENUM (
  'chest', 'upper_back_lats', 'front_delts', 'rear_delts',
  'triceps', 'biceps', 'quads', 'hamstrings_glutes'
);  -- extend later with: ALTER TYPE muscle_group ADD VALUE 'calves';

-- ───────────────────────── Users & profiles ─────────────────────────
CREATE TABLE users (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  role          user_role   NOT NULL,
  phone         text        UNIQUE,
  email         text        UNIQUE,
  password_hash text,
  full_name     text        NOT NULL,
  locale        text        NOT NULL DEFAULT 'ar',
  is_active     boolean     NOT NULL DEFAULT true,
  created_at    timestamptz NOT NULL DEFAULT now(),
  CHECK (phone IS NOT NULL OR email IS NOT NULL)
);

CREATE TABLE coach_profiles (
  user_id         uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  is_founder      boolean NOT NULL DEFAULT false,        -- مدرب مؤسس / شريك ترويجي
  founder_since   date,                                   -- بداية نافذة التأهيل 90 يوم
  referral_code   text UNIQUE,
  bio             text
);

CREATE TABLE trainee_profiles (
  user_id       uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  coach_id      uuid REFERENCES users(id) ON DELETE SET NULL,
  gender        gender NOT NULL,
  birth_date    date,
  goals         text,
  injury_notes  text,
  is_active     boolean NOT NULL DEFAULT true,           -- يُحسب في الفاتورة إذا كان نشط
  sessions_total int NOT NULL DEFAULT 0,
  sessions_used  int NOT NULL DEFAULT 0 CHECK (sessions_used >= 0),
  protein_target_g int,
  calories_target  int,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_trainee_coach_active ON trainee_profiles (coach_id) WHERE is_active;

CREATE TABLE injuries (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trainee_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  muscle      muscle_group,
  description text NOT NULL,
  started_on  date NOT NULL DEFAULT current_date,
  resolved_on date
);
CREATE INDEX ix_injuries_active ON injuries (trainee_id) WHERE resolved_on IS NULL;

-- ───────────────────────── Billing & referrals ─────────────────────────
CREATE TABLE invoices (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  coach_id         uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  period_start     date NOT NULL,
  period_end       date NOT NULL,
  active_trainees  int  NOT NULL CHECK (active_trainees >= 0),
  amount_sar       numeric(10,2) NOT NULL,   -- 250 + max(0, n-10)*20 (قبل الضريبة)
  vat_sar          numeric(10,2) NOT NULL DEFAULT 0,
  status           invoice_status NOT NULL DEFAULT 'draft',
  paid_at          timestamptz,
  UNIQUE (coach_id, period_start)
);
CREATE INDEX ix_invoices_coach_status ON invoices (coach_id, status);

CREATE TABLE referrals (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  founder_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  referred_id   uuid NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE, -- المدرب يُحال مرة واحدة
  referred_at   date NOT NULL DEFAULT current_date,
  qualified_at  date,                       -- بعد سداد دورتي فواتير
  CHECK (founder_id <> referred_id)
);
CREATE INDEX ix_referrals_founder ON referrals (founder_id);

CREATE TABLE commission_payouts (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  founder_id   uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  period_start date NOT NULL,
  rate_pct     numeric(5,2) NOT NULL,
  base_sar     numeric(12,2) NOT NULL,
  amount_sar   numeric(12,2) NOT NULL,
  paid_at      timestamptz,
  UNIQUE (founder_id, period_start)
);

-- ───────────────────────── Daily logs ─────────────────────────
CREATE TABLE readiness_logs (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trainee_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  log_date    date NOT NULL,
  score       smallint NOT NULL CHECK (score BETWEEN 0 AND 100),
  sleep_hours numeric(4,2),
  hrv_ms      numeric(6,2),
  source      readiness_source NOT NULL,
  UNIQUE (trainee_id, log_date)
);

CREATE TABLE nutrition_daily_logs (
  trainee_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  log_date    date NOT NULL,
  protein_ok  boolean NOT NULL DEFAULT false,
  calories_ok boolean NOT NULL DEFAULT false,
  water_ok    boolean NOT NULL DEFAULT false,
  PRIMARY KEY (trainee_id, log_date)
);

-- ───────────────────────── Exercise catalog ─────────────────────────
CREATE TABLE exercises (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name_ar           text NOT NULL,
  name_en           text NOT NULL UNIQUE,
  primary_muscles   muscle_group[] NOT NULL CHECK (cardinality(primary_muscles) > 0),
  secondary_muscles muscle_group[] NOT NULL DEFAULT '{}',
  video_male_url    text,
  video_female_url  text,
  safety_cue        text
);
CREATE INDEX ix_exercises_primary ON exercises USING gin (primary_muscles);

-- ───────────────────────── Programs & logging ─────────────────────────
CREATE TABLE workout_programs (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trainee_id  uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  coach_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title       text NOT NULL,
  week_start  date NOT NULL,
  is_active   boolean NOT NULL DEFAULT true,
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX ix_programs_trainee_week ON workout_programs (trainee_id, week_start);

CREATE TABLE workout_items (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  program_id    uuid NOT NULL REFERENCES workout_programs(id) ON DELETE CASCADE,
  exercise_id   uuid NOT NULL REFERENCES exercises(id) ON DELETE RESTRICT,
  day_index     smallint NOT NULL CHECK (day_index BETWEEN 0 AND 6),
  position      smallint NOT NULL DEFAULT 0,
  sets          smallint NOT NULL CHECK (sets > 0),
  reps          text NOT NULL,                -- "8-10" or "12"
  weight_kg     numeric(6,2),
  notes         text
);
CREATE INDEX ix_items_program ON workout_items (program_id, day_index, position);

CREATE TABLE set_logs (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  workout_item_id  uuid NOT NULL REFERENCES workout_items(id) ON DELETE CASCADE,
  set_number       smallint NOT NULL,
  reps_done        smallint,
  weight_kg        numeric(6,2),
  completed_at     timestamptz NOT NULL DEFAULT now(),
  UNIQUE (workout_item_id, set_number)
);

-- سجل التعديلات (يستخدمه التخفيف التلقائي Auto-Deload)
CREATE TABLE program_changes (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  program_id  uuid NOT NULL REFERENCES workout_programs(id) ON DELETE CASCADE,
  changed_by  uuid REFERENCES users(id) ON DELETE SET NULL,
  reason      text NOT NULL,                 -- 'auto_deload' / 'manual' / 'voice_dictation'
  before_json jsonb NOT NULL,
  after_json  jsonb NOT NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);

-- ───────────────────────── Progress ─────────────────────────
CREATE TABLE progress_photos (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trainee_id   uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  week_start   date NOT NULL,
  angle        photo_angle NOT NULL,
  face_blurred boolean NOT NULL DEFAULT false,
  storage_key  text NOT NULL,                 -- مفتاح الكائن في التخزين المشفّر
  uploaded_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (trainee_id, week_start, angle)
);

CREATE TABLE inbody_scans (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trainee_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  scanned_on     date NOT NULL,
  weight_kg      numeric(5,2),
  muscle_mass_kg numeric(5,2),
  body_fat_pct   numeric(4,1) CHECK (body_fat_pct BETWEEN 0 AND 80),
  source_key     text                         -- صورة الورقة إن وُجدت
);
CREATE INDEX ix_inbody_trainee_date ON inbody_scans (trainee_id, scanned_on DESC);

COMMIT;
