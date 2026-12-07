# FORMA — المرحلة 1

## وش فيه هالنسخة

| الجزء | الحالة |
|---|---|
| قاعدة البيانات `backend/migrations/001_init.sql` | ✅ مجرّبة على PostgreSQL حقيقي (15 جدول) |
| محرك العضلات 1.0x / 0.5x + التشخيص | ✅ مكتوب ومختبر (Python) |
| التخفيف التلقائي (Auto-Deload) | ✅ مكتوب ومختبر |
| الفاتورة (250 + 20) والعمولات (15/20/25%) | ✅ مكتوب ومختبر |
| السيرفر FastAPI: دخول، لوحة المدرب، تحليل العضلات، التخفيف، الفاتورة، العمولة، الجاهزية، التغذية، توكن مكالمة LiveKit | ✅ مكتوب، وكل استعلامات SQL مجرّبة على PostgreSQL |
| `forma_core` (الألوان، المحرك، الفوترة، عميل API، شاشة الدخول، مؤشر الجاهزية) | ⚠️ مكتوب، **ما انبنى** (Flutter غير متوفر عندي) |
| تطبيق المدرب: لوحة المتدربين + شاشة تحليل العضلات + زر التخفيف | ⚠️ مكتوب، ما انبنى |
| تطبيق المتدرب: مؤشر الجاهزية + الاستبيان الصباحي + التزام التغذية | ⚠️ مكتوب، ما انبنى |

**المراحل الجاية:** مكتبة الفيديو، صور التطور مع طمس الوجه، InBody، الإملاء الصوتي (Gemini)، المساعد الصوتي، شاشة المكالمة، HealthKit / Health Connect، لوحة الأدمن.

---

## 1) تشغيل تطبيقات Flutter (على جهازك)

المجلدات فيها كود `lib` فقط. لازم تولّد ملفات أندرويد و iOS مرة وحدة:

```bash
cd apps/coach_app
flutter create . --org com.forma --project-name coach_app --platforms android,ios
flutter pub get
flutter run            # يشتغل بالبيانات التجريبية (Demo)
```

ونفس الشي لـ `apps/trainee_app` (غيّر `--project-name trainee_app`).

> `flutter create .` ما يمسح ملفاتك داخل `lib`، يضيف الناقص بس. لو طلب استبدال `lib/main.dart` قل لا.
> إذا جاك خطأ عند البناء، انسخ رسالة الخطأ كاملة وأرسلها لي.

اختبار المحرك:
```bash
cd packages/forma_core && flutter test
```

## 2) تشغيل السيرفر

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate          # ويندوز
pip install -r requirements.txt
psql -U postgres -c "CREATE DATABASE forma"
psql -U postgres -d forma -f migrations/001_init.sql
python -m unittest tests.test_engines     # لازم تطلع 13 OK
uvicorn app.main:app --reload
```

ملف `backend/.env`:
```
DATABASE_URL=postgresql+asyncpg://postgres:PASSWORD@localhost:5432/forma
JWT_SECRET=اكتب-نص-عشوائي-طويل
LIVEKIT_URL=wss://...
LIVEKIT_API_KEY=...
LIVEKIT_API_SECRET=...
```

صفحة تجربة الـ API: http://localhost:8000/docs

## 3) ربط التطبيق بالسيرفر

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:8000     # محاكي أندرويد
flutter run --dart-define=API_URL=http://IP-جهازك:8000      # جوال حقيقي على نفس الشبكة
```

## قرارات أخذتها لأن الموجّه ما حددها (عدّلها لو تبي)

- **8 إلى أقل من 10 جولات** = "قريب من المثالي" (عنبري)، و**أكثر من 16 إلى 18** = "أعلى من المثالي" (عنبري). الموجّه حدد فقط أقل من 8، و10–16، وفوق 18.
- **التخفيف التلقائي:** الجاهزية الحمراء تخلي الجولات ×0.6 والوزن ×0.9. الإصابة على العضلة الأساسية للتمرين تخليها ×0.5 والوزن ×0.8. أقل شي جولة وحدة، والوزن يتقرّب لأقرب 0.5 كغ. الأرقام في `backend/app/engines/deload.py`.
- **العمولة** تنحسب من اشتراكات المدربين المحالين **قبل الضريبة**.
- **"مؤهل"** = نشط ودفع فاتورتين. والـ **25% الدائمة** تنقفل إذا وصل 25 مؤهل خلال 90 يوم من `founder_since`. إذا وصل 25 بعد النافذة ياخذ 25% بدون قفل (تنزل لو نقصوا).
- **بداية الأسبوع** يوم الأحد.
- **الضريبة 15%** تنضاف فوق السعر (250 قبل الضريبة).
