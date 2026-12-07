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
    SELECT count(*) FILTER (WHERE protein_ok AND calories_ok) AS ok_days
    FROM nutrition_daily_logs nl
    WHERE nl.trainee_id = u.id AND nl.log_date > :today - 7 AND nl.log_date <= :today
) n ON true
WHERE tp.coach_id = :coach AND tp.is_active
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
INSERT INTO nutrition_daily_logs (trainee_id, log_date, protein_ok, calories_ok, water_ok)
VALUES (:t, :d, :p, :c, :w)
ON CONFLICT (trainee_id, log_date) DO UPDATE
SET protein_ok = EXCLUDED.protein_ok, calories_ok = EXCLUDED.calories_ok,
    water_ok = EXCLUDED.water_ok
"""

COUNT_ACTIVE_TRAINEES = """
SELECT count(*) FROM trainee_profiles WHERE coach_id = :coach AND is_active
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
