"""SQL used by the routers (kept in one place so it can be tested against PostgreSQL)."""

COACH_TRAINEES = """
SELECT u.id, u.full_name, tp.sessions_used, tp.sessions_total,
       r.score AS readiness,
       COALESCE(n.ok_days, 0) AS ok_days,
       EXISTS (SELECT 1 FROM injuries i
               WHERE i.trainee_id = u.id AND i.resolved_on IS NULL) AS has_injury
FROM trainee_profiles tp
JOIN users u ON u.id = tp.user_id
LEFT JOIN readiness_logs r ON r.trainee_id = u.id AND r.log_date = :today
LEFT JOIN LATERAL (
    SELECT count(*) FILTER (
             WHERE nl.protein_g >= COALESCE(tp.protein_target_g, 160) * 0.9
               AND nl.calories BETWEEN COALESCE(tp.calories_target, 2270) * 0.9
                                   AND COALESCE(tp.calories_target, 2270) * 1.1
           ) AS ok_days
    FROM nutrition_daily_logs nl
    WHERE nl.trainee_id = u.id AND nl.log_date > :today - 7 AND nl.log_date <= :today
) n ON true
WHERE tp.coach_id = :coach AND tp.is_active AND (tp.access_ends_on IS NULL OR tp.access_ends_on >= :today)
ORDER BY r.score ASC NULLS FIRST, u.full_name
"""

WEEK_ITEMS = """
SELECT wi.id::text AS item_id, wi.sets, wi.weight_kg,
       e.primary_muscles::text[] AS primary_muscles,
       e.secondary_muscles::text[] AS secondary_muscles
FROM workout_programs p
JOIN workout_items wi ON wi.program_id = p.id
JOIN exercises e ON e.id = wi.exercise_id
WHERE p.trainee_id = :trainee AND p.is_active AND p.week_start = :week
"""

ACTIVE_PROGRAM = """
SELECT id FROM workout_programs
WHERE trainee_id = :trainee AND is_active AND week_start = :week
LIMIT 1
"""

LATEST_READINESS = """
SELECT score FROM readiness_logs WHERE trainee_id = :trainee AND log_date = :today
"""

ACTIVE_INJURED_MUSCLES = """
SELECT DISTINCT muscle::text FROM injuries
WHERE trainee_id = :trainee AND resolved_on IS NULL AND muscle IS NOT NULL
"""

UPDATE_ITEM = "UPDATE workout_items SET sets = :sets, weight_kg = :weight WHERE id = CAST(:id AS uuid)"

LOG_CHANGE = """
INSERT INTO program_changes (program_id, changed_by, reason, before_json, after_json)
VALUES (:program, :by, :reason, CAST(:before AS jsonb), CAST(:after AS jsonb))
"""

UPSERT_READINESS = """
INSERT INTO readiness_logs (trainee_id, log_date, score, sleep_hours, hrv_ms, source)
VALUES (:t, :d, :score, :sleep, :hrv, CAST(:src AS readiness_source))
ON CONFLICT (trainee_id, log_date) DO UPDATE
SET score = EXCLUDED.score, sleep_hours = EXCLUDED.sleep_hours,
    hrv_ms = EXCLUDED.hrv_ms, source = EXCLUDED.source
"""

UPSERT_NUTRITION = """
INSERT INTO nutrition_daily_logs (trainee_id, log_date, protein_g, carbs_g, fat_g, calories, water_ml)
VALUES (:t, :d, :p, :c, :f, :kcal, :water)
ON CONFLICT (trainee_id, log_date) DO UPDATE
SET protein_g = EXCLUDED.protein_g, carbs_g = EXCLUDED.carbs_g, fat_g = EXCLUDED.fat_g,
    calories = EXCLUDED.calories, water_ml = EXCLUDED.water_ml
"""

COUNT_ACTIVE_TRAINEES = """
SELECT count(*) FROM trainee_profiles tp WHERE tp.coach_id = :coach AND tp.is_active AND (tp.access_ends_on IS NULL OR tp.access_ends_on >= :today)
"""

FOUNDER_REFERRALS = """
SELECT r.referred_at, r.qualified_at,
       (SELECT count(*) FROM invoices i
        WHERE i.coach_id = r.referred_id AND i.status = 'paid') AS paid_cycles,
       u.is_active,
       COALESCE((SELECT i.amount_sar FROM invoices i
                 WHERE i.coach_id = r.referred_id AND i.status = 'paid'
                   AND i.period_start = :period), 0) AS period_revenue
FROM referrals r JOIN users u ON u.id = r.referred_id
WHERE r.founder_id = :founder
"""

FOUNDER_SINCE = "SELECT founder_since FROM coach_profiles WHERE user_id = :founder AND is_founder"

TRAINEE_COACH = "SELECT coach_id FROM trainee_profiles WHERE user_id = :trainee"

LOGIN = """
SELECT id, role::text, password_hash FROM users
WHERE (phone = :login OR email = :login) AND is_active
"""

EXERCISES = """
SELECT id::text, name_ar, name_en, primary_muscles::text[] AS primary_muscles,
       secondary_muscles::text[] AS secondary_muscles, video_male_url, video_female_url,
       COALESCE(safety_cue, '') AS safety_cue
FROM exercises ORDER BY name_ar
"""

PROGRAM_ITEMS = """
SELECT wi.id::text, wi.sets, wi.reps, wi.weight_kg, wi.day_index, (wi.done_on = :today) AS done,
       json_build_object(
         'id', e.id::text, 'name_ar', e.name_ar, 'name_en', e.name_en,
         'primary_muscles', e.primary_muscles::text[], 'secondary_muscles', e.secondary_muscles::text[],
         'video_male_url', e.video_male_url, 'video_female_url', e.video_female_url,
         'safety_cue', COALESCE(e.safety_cue, '')) AS exercise
FROM workout_programs p
JOIN workout_items wi ON wi.program_id = p.id
JOIN exercises e ON e.id = wi.exercise_id
WHERE p.trainee_id = :trainee AND p.is_active AND p.week_start = :week
ORDER BY wi.day_index, wi.position
"""

CREATE_PROGRAM = """
INSERT INTO workout_programs (trainee_id, coach_id, title, week_start)
VALUES (:trainee, :coach, :title, :week) RETURNING id
"""

INSERT_ITEM = """
INSERT INTO workout_items (program_id, exercise_id, day_index, position, sets, reps, weight_kg)
VALUES (:program, CAST(:exercise AS uuid), :day,
        (SELECT COALESCE(max(position), -1) + 1 FROM workout_items WHERE program_id = :program AND day_index = :day),
        :sets, :reps, :weight)
RETURNING id::text
"""

INBODY_LIST = """
SELECT scanned_on, weight_kg, muscle_mass_kg, body_fat_pct
FROM inbody_scans WHERE trainee_id = :trainee ORDER BY scanned_on
"""

INBODY_INSERT = """
INSERT INTO inbody_scans (trainee_id, scanned_on, weight_kg, muscle_mass_kg, body_fat_pct)
VALUES (:trainee, :d, :w, :m, :f)
"""

PHOTOS_LIST = """
SELECT angle::text, week_start, storage_key FROM progress_photos
WHERE trainee_id = :trainee ORDER BY week_start, angle
"""

PHOTO_UPSERT = """
INSERT INTO progress_photos (trainee_id, week_start, angle, face_blurred, storage_key)
VALUES (:trainee, :week, CAST(:angle AS photo_angle), :blurred, :key)
ON CONFLICT (trainee_id, week_start, angle) DO UPDATE
SET face_blurred = EXCLUDED.face_blurred, storage_key = EXCLUDED.storage_key, uploaded_at = now()
"""

TRAINEE_TARGETS = """
SELECT protein_target_g, carbs_target_g, fat_target_g, calories_target, water_target_ml, gender::text
FROM trainee_profiles WHERE user_id = :trainee
"""

TODAY_NUTRITION = """
SELECT protein_g, carbs_g, fat_g, calories, water_ml FROM nutrition_daily_logs
WHERE trainee_id = :trainee AND log_date = :today
"""

TRAINEE_ACCESS = """
SELECT me.full_name, me.email, me.phone, me.created_at AS joined_at, tp.gender, tp.birth_date, tp.goals,
       tp.sessions_used, tp.sessions_total,
       (tp.is_active AND (tp.access_ends_on IS NULL OR tp.access_ends_on >= :today)) AS active, tp.access_ends_on, tp.ended_at, u.full_name AS coach_name, tp.coach_id
FROM trainee_profiles tp JOIN users me ON me.id = tp.user_id LEFT JOIN users u ON u.id = tp.coach_id
WHERE tp.user_id = :trainee
"""

ARCHIVED_TRAINEES = """
SELECT u.id, u.full_name, tp.sessions_used, tp.sessions_total, tp.ended_at, tp.access_ends_on
FROM trainee_profiles tp JOIN users u ON u.id = tp.user_id
WHERE tp.coach_id = :coach AND NOT (tp.is_active AND (tp.access_ends_on IS NULL OR tp.access_ends_on >= :today))
ORDER BY COALESCE(tp.ended_at::date, tp.access_ends_on) DESC NULLS LAST
"""

CREATE_INVITE = """
INSERT INTO invites (code, coach_id, access_days, expires_at)
VALUES (:code, :coach, :days, now() + interval '7 days')
RETURNING expires_at
"""

LOCK_INVITE = """
SELECT coach_id, access_days FROM invites
WHERE code = :code AND used_by IS NULL AND expires_at > now()
FOR UPDATE
"""

LOGIN_TAKEN = "SELECT 1 FROM users WHERE email = :email OR phone = :phone"

CREATE_TRAINEE_USER = """
INSERT INTO users (role, email, phone, full_name, password_hash)
VALUES ('trainee', :email, :phone, :name, :hash) RETURNING id
"""

CREATE_TRAINEE_PROFILE = """
INSERT INTO trainee_profiles (user_id, coach_id, gender, access_ends_on)
VALUES (:trainee, :coach, CAST(:gender AS gender), CAST(:ends AS date))
"""

USE_INVITE = "UPDATE invites SET used_by = :trainee, used_at = now() WHERE code = :code"

END_TRAINEE = """
UPDATE trainee_profiles SET is_active = false, ended_at = now()
WHERE user_id = :trainee AND coach_id = :coach
"""

REACTIVATE_TRAINEE = """
UPDATE trainee_profiles SET is_active = true, ended_at = NULL, access_ends_on = CAST(:ends AS date)
WHERE user_id = :trainee AND coach_id = :coach
"""
