"""Demo data: exercises + one coach + one trainee with a program this week.

Run inside the api container:  python -m app.seed
Prints the generated passwords once. Safe to re-run (skips if the coach exists).
"""
import asyncio
import secrets
from datetime import date, timedelta

from sqlalchemy import text

from .auth import pwd
from .db import engine

VIDEO = "https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4"

EXERCISES = [
    ("بنش برس", "Bench Press", ["chest"], ["triceps", "front_delts"],
     "ثبّت لوحي الكتف على البنش ولا ترفع الحوض. استخدم مساعد في الأوزان الثقيلة."),
    ("ضغط دمبل مائل", "Incline Dumbbell Press", ["chest"], ["front_delts", "triceps"],
     "زاوية البنش 30 إلى 45 درجة، ونزّل الدمبل ببطء."),
    ("سحب أمامي", "Lat Pulldown", ["upper_back_lats"], ["biceps", "rear_delts"],
     "اسحب البار للصدر مو خلف الرقبة، وصدرك مرفوع."),
    ("تجديف بالبار", "Barbell Row", ["upper_back_lats"], ["biceps", "rear_delts"],
     "ظهرك مستقيم ومحايد، والحركة من الكوع مو من أسفل الظهر."),
    ("ضغط أكتاف", "Overhead Press", ["front_delts"], ["triceps"],
     "شد البطن والأرداف عشان ما تقوّس أسفل الظهر."),
    ("رفرفة خلفي", "Reverse Fly", ["rear_delts"], ["upper_back_lats"],
     "وزن خفيف وحركة متحكم فيها، والكوع مثني شوي."),
    ("بايسبس بالدمبل", "Dumbbell Curl", ["biceps"], [], "ثبّت الكوع جنب جسمك ولا تتأرجح."),
    ("ترايسبس بالكيبل", "Cable Pushdown", ["triceps"], [], "الكوع ثابت، والفرد كامل تحت."),
    ("سكوات", "Back Squat", ["quads"], ["hamstrings_glutes"],
     "الركبة مع اتجاه أصابع القدم، والظهر محايد. استخدم مساند الأمان."),
    ("رفعة رومانية", "Romanian Deadlift", ["hamstrings_glutes"], ["upper_back_lats"],
     "الحركة من الحوض للخلف، والبار قريب من رجولك."),
    ("دفع أرجل", "Leg Press", ["quads"], ["hamstrings_glutes"],
     "لا تقفل الركبة في الأعلى، وأسفل ظهرك ملاصق للمقعد."),
]

# (exercise name_en, day_index, sets, reps, weight)
PROGRAM = [
    ("Bench Press", 0, 4, "8-10", 80), ("Incline Dumbbell Press", 0, 3, "10-12", 28),
    ("Overhead Press", 0, 3, "8-10", 40), ("Cable Pushdown", 0, 3, "12-15", 25),
    ("Back Squat", 1, 5, "6-8", 100), ("Leg Press", 1, 4, "10-12", 180),
    ("Romanian Deadlift", 1, 4, "8-10", 90), ("Lat Pulldown", 2, 4, "10-12", 60),
    ("Barbell Row", 2, 4, "8-10", 70), ("Dumbbell Curl", 2, 3, "10-12", 14),
]


def _arr(xs: list[str]) -> str:
    return "{" + ",".join(xs) + "}"


async def main() -> None:
    async with engine.begin() as db:
        if (await db.execute(text("SELECT 1 FROM users WHERE email='coach@forma.test'"))).first():
            print("Demo data already exists — nothing to do.")
            return

        for ar, en, prim, sec, cue in EXERCISES:
            await db.execute(text(
                "INSERT INTO exercises (name_ar, name_en, primary_muscles, secondary_muscles, "
                "video_male_url, video_female_url, safety_cue) VALUES "
                "(:ar, :en, CAST(:p AS muscle_group[]), CAST(:s AS muscle_group[]), :v, :v, :cue) "
                "ON CONFLICT (name_en) DO NOTHING"),
                {"ar": ar, "en": en, "p": _arr(prim), "s": _arr(sec), "v": VIDEO, "cue": cue})

        coach_pw, trainee_pw = secrets.token_urlsafe(9), secrets.token_urlsafe(9)
        coach = (await db.execute(text(
            "INSERT INTO users (role, email, full_name, password_hash) "
            "VALUES ('coach', 'coach@forma.test', 'كابتن تجريبي', :h) RETURNING id"),
            {"h": pwd.hash(coach_pw)})).scalar_one()
        await db.execute(text(
            "INSERT INTO coach_profiles (user_id, is_founder, founder_since, referral_code) "
            "VALUES (:u, true, current_date, 'DEMO')"), {"u": coach})
        trainee = (await db.execute(text(
            "INSERT INTO users (role, email, full_name, password_hash) "
            "VALUES ('trainee', 'trainee@forma.test', 'متدرب تجريبي', :h) RETURNING id"),
            {"h": pwd.hash(trainee_pw)})).scalar_one()
        await db.execute(text(
            "INSERT INTO trainee_profiles (user_id, coach_id, gender, sessions_total, sessions_used, "
            "protein_target_g, carbs_target_g, fat_target_g, calories_target, water_target_ml) "
            "VALUES (:t, :c, 'male', 12, 3, 160, 250, 70, 2270, 3000)"), {"t": trainee, "c": coach})

        today = date.today()
        week = today - timedelta(days=(today.weekday() + 1) % 7)
        program = (await db.execute(text(
            "INSERT INTO workout_programs (trainee_id, coach_id, title, week_start) "
            "VALUES (:t, :c, 'برنامج تجريبي', :w) RETURNING id"),
            {"t": trainee, "c": coach, "w": week})).scalar_one()
        for pos, (en, day, sets, reps, w) in enumerate(PROGRAM):
            await db.execute(text(
                "INSERT INTO workout_items (program_id, exercise_id, day_index, position, sets, reps, weight_kg) "
                "SELECT :p, id, :d, :pos, :s, :r, :w FROM exercises WHERE name_en = :en"),
                {"p": program, "d": day, "pos": pos, "s": sets, "r": reps, "w": w, "en": en})

        for i, (wkg, smm, pbf) in enumerate([(88.4, 36.1, 24.8), (86.9, 36.6, 23.1), (85.7, 37.0, 21.9)]):
            await db.execute(text(
                "INSERT INTO inbody_scans (trainee_id, scanned_on, weight_kg, muscle_mass_kg, body_fat_pct) "
                "VALUES (:t, :d, :w, :m, :f)"),
                {"t": trainee, "d": today - timedelta(days=28 * (2 - i)), "w": wkg, "m": smm, "f": pbf})

    print("\n========== FORMA demo accounts ==========")
    print(f"Coach   : coach@forma.test   / {coach_pw}")
    print(f"Trainee : trainee@forma.test / {trainee_pw}")
    print("Save these now — they are not stored anywhere in plain text.")
    print("=========================================\n")


if __name__ == "__main__":
    asyncio.run(main())
