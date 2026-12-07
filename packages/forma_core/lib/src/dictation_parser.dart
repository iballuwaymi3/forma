import 'exercises.dart';

/// يحوّل جملة مثل "بنش برس 4 جولات 10 تكرار 80 كيلو" إلى تمرين منظم.
/// هذا محلل محلي (بدون إنترنت). لما يرتبط السيرفر، Gemini يعطي نتيجة أدق للجمل المعقدة.
class DictationResult {
  const DictationResult({this.exercise, this.sets, this.reps, this.weightKg});
  final Exercise? exercise;
  final int? sets;
  final String? reps;
  final double? weightKg;

  bool get isComplete => exercise != null && sets != null;
}

const _arabicDigits = {
  '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4',
  '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9', '٫': '.',
};

const _wordNumbers = {
  'واحد': '1', 'وحدة': '1', 'اثنين': '2', 'ثنتين': '2', 'ثلاث': '3', 'ثلاثة': '3',
  'اربع': '4', 'أربع': '4', 'اربعة': '4', 'أربعة': '4', 'خمس': '5', 'خمسة': '5',
  'ست': '6', 'ستة': '6', 'سبع': '7', 'سبعة': '7', 'ثمان': '8', 'ثمانية': '8', 'ثمنية': '8',
  'تسع': '9', 'تسعة': '9', 'عشر': '10', 'عشرة': '10', 'اثنعش': '12', 'خمسطعش': '15',
  'عشرين': '20',
};

String normalizeArabic(String input) {
  var s = input.toLowerCase();
  _arabicDigits.forEach((k, v) => s = s.replaceAll(k, v));
  s = s
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[ً-ْ]'), ''); // تشكيل
  final words = s.split(RegExp(r'\s+')).map((w) {
    for (final e in _wordNumbers.entries) {
      final key = e.key
          .replaceAll(RegExp('[أإآ]'), 'ا')
          .replaceAll('ة', 'ه');
      if (w == key) return e.value;
    }
    return w;
  });
  return words.join(' ');
}

const _num = r'(\d+(?:\.\d+)?)';
const _range = r'(\d+(?:\s*(?:-|الي|الى|لـ|ل)\s*\d+)?)';

DictationResult parseDictation(String text, List<Exercise> catalog) {
  final s = normalizeArabic(text);

  Exercise? best;
  var bestLen = 0;
  for (final ex in catalog) {
    for (final name in [ex.nameAr, ex.nameEn, ...ex.aliases]) {
      final n = normalizeArabic(name);
      if (n.isNotEmpty && s.contains(n) && n.length > bestLen) {
        best = ex;
        bestLen = n.length;
      }
    }
  }

  int? sets;
  final setsM = RegExp('$_num\\s*(?:جولات|جوله|جولتين|سيت|سيتات|مجموعات|مجموعه|sets?)').firstMatch(s);
  if (setsM != null) sets = double.parse(setsM.group(1)!).round();

  String? reps;
  final repsM = RegExp('$_range\\s*(?:تكرار|تكرارات|عده|عدات|ريب|ريبات|reps?)').firstMatch(s);
  if (repsM != null) {
    reps = repsM.group(1)!.replaceAll(RegExp(r'\s*(?:الي|الى|لـ|ل)\s*'), '-').replaceAll(' ', '');
  }

  double? weight;
  final wM = RegExp('$_num\\s*(?:كيلو|كيلوات|كغ|كجم|kg|kilo)').firstMatch(s);
  if (wM != null) weight = double.parse(wM.group(1)!);

  return DictationResult(exercise: best, sets: sets, reps: reps, weightKg: weight);
}
