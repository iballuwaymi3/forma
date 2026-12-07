-- FORMA v2: التغذية بالأرقام بدل نعم/لا + أهداف الكابتن
BEGIN;

ALTER TABLE nutrition_daily_logs
  ADD COLUMN protein_g  smallint NOT NULL DEFAULT 0 CHECK (protein_g  BETWEEN 0 AND 1000),
  ADD COLUMN carbs_g    smallint NOT NULL DEFAULT 0 CHECK (carbs_g    BETWEEN 0 AND 2000),
  ADD COLUMN fat_g      smallint NOT NULL DEFAULT 0 CHECK (fat_g      BETWEEN 0 AND 1000),
  ADD COLUMN calories   smallint NOT NULL DEFAULT 0 CHECK (calories   BETWEEN 0 AND 15000),
  ADD COLUMN water_ml   smallint NOT NULL DEFAULT 0 CHECK (water_ml   BETWEEN 0 AND 10000);

-- الأعمدة القديمة ما عاد نحتاجها
ALTER TABLE nutrition_daily_logs
  DROP COLUMN protein_ok,
  DROP COLUMN calories_ok,
  DROP COLUMN water_ok;

ALTER TABLE trainee_profiles
  ADD COLUMN carbs_target_g  int,
  ADD COLUMN fat_target_g    int,
  ADD COLUMN water_target_ml int DEFAULT 3000;

-- علامة إنجاز التمرين اليومي
ALTER TABLE workout_items ADD COLUMN done_on date;

COMMIT;
