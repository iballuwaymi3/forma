import 'muscle_engine.dart';

/// Exercise catalog model + demo catalog.
class Exercise {
  const Exercise({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.primary,
    this.secondary = const [],
    this.videoMaleUrl,
    this.videoFemaleUrl,
    this.safetyCue = '',
    this.aliases = const [],
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final List<String> primary;
  final List<String> secondary;
  final String? videoMaleUrl;
  final String? videoFemaleUrl;
  final String safetyCue;

  /// أسماء ثانية يستخدمها الإملاء الصوتي للتعرّف على التمرين
  final List<String> aliases;

  String? videoFor({required bool female}) =>
      female ? (videoFemaleUrl ?? videoMaleUrl) : (videoMaleUrl ?? videoFemaleUrl);

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'] as String,
        nameAr: j['name_ar'] as String,
        nameEn: j['name_en'] as String,
        primary: (j['primary_muscles'] as List).cast<String>(),
        secondary: (j['secondary_muscles'] as List).cast<String>(),
        videoMaleUrl: j['video_male_url'] as String?,
        videoFemaleUrl: j['video_female_url'] as String?,
        safetyCue: (j['safety_cue'] as String?) ?? '',
      );
}

/// تمرين داخل برنامج المتدرب
class ProgramItem {
  ProgramItem({
    required this.exercise,
    required this.sets,
    required this.reps,
    this.weightKg,
    this.dayIndex = 0,
    this.done = false,
    this.id,
  });

  final String? id;
  final Exercise exercise;
  int sets;
  String reps;
  double? weightKg;
  int dayIndex;
  bool done;

  String get summaryAr =>
      '$sets جولات × $reps${weightKg != null ? ' · ${_fmt(weightKg!)} كغ' : ''}';

  static String _fmt(double w) => w == w.roundToDouble() ? w.toStringAsFixed(0) : w.toStringAsFixed(1);
}

/// فيديو تجريبي عام (يُستبدل بمكتبة FORMA الحقيقية)
const _demoVideo = 'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4';

const demoExercises = <Exercise>[
  Exercise(
    id: 'e1', nameAr: 'بنش برس', nameEn: 'Bench Press',
    primary: ['chest'], secondary: ['triceps', 'front_delts'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'ثبّت لوحي الكتف على البنش ولا ترفع الحوض. استخدم مساعد في الأوزان الثقيلة.',
    aliases: ['بنش', 'بنج', 'bench', 'ضغط صدر بالبار'],
  ),
  Exercise(
    id: 'e2', nameAr: 'ضغط دمبل مائل', nameEn: 'Incline Dumbbell Press',
    primary: ['chest'], secondary: ['front_delts', 'triceps'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'زاوية البنش 30 إلى 45 درجة، ونزّل الدمبل ببطء.',
    aliases: ['مائل', 'incline', 'انكلاين'],
  ),
  Exercise(
    id: 'e3', nameAr: 'سحب أمامي', nameEn: 'Lat Pulldown',
    primary: ['upper_back_lats'], secondary: ['biceps', 'rear_delts'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'اسحب البار للصدر مو خلف الرقبة، وصدرك مرفوع.',
    aliases: ['سحب امامي', 'سحب', 'pulldown', 'لات'],
  ),
  Exercise(
    id: 'e4', nameAr: 'تجديف بالبار', nameEn: 'Barbell Row',
    primary: ['upper_back_lats'], secondary: ['biceps', 'rear_delts'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'ظهرك مستقيم ومحايد، والحركة من الكوع مو من أسفل الظهر.',
    aliases: ['تجديف', 'row', 'رو'],
  ),
  Exercise(
    id: 'e5', nameAr: 'ضغط أكتاف', nameEn: 'Overhead Press',
    primary: ['front_delts'], secondary: ['triceps'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'شد البطن والأرداف عشان ما تقوّس أسفل الظهر.',
    aliases: ['اكتاف', 'أكتاف', 'shoulder press', 'overhead'],
  ),
  Exercise(
    id: 'e6', nameAr: 'رفرفة خلفي', nameEn: 'Reverse Fly',
    primary: ['rear_delts'], secondary: ['upper_back_lats'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'وزن خفيف وحركة متحكم فيها، والكوع مثني شوي.',
    aliases: ['رفرفة', 'خلفي', 'reverse fly', 'ريفرس'],
  ),
  Exercise(
    id: 'e7', nameAr: 'بايسبس بالدمبل', nameEn: 'Dumbbell Curl',
    primary: ['biceps'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'ثبّت الكوع جنب جسمك ولا تتأرجح.',
    aliases: ['بايسبس', 'باي', 'curl', 'كيرل'],
  ),
  Exercise(
    id: 'e8', nameAr: 'ترايسبس بالكيبل', nameEn: 'Cable Pushdown',
    primary: ['triceps'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'الكوع ثابت، والفرد كامل تحت.',
    aliases: ['ترايسبس', 'تراي', 'pushdown', 'بوش داون'],
  ),
  Exercise(
    id: 'e9', nameAr: 'سكوات', nameEn: 'Back Squat',
    primary: ['quads'], secondary: ['hamstrings_glutes'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'الركبة مع اتجاه أصابع القدم، والظهر محايد. استخدم مساند الأمان.',
    aliases: ['سكوات', 'سكوت', 'squat', 'قرفصاء'],
  ),
  Exercise(
    id: 'e10', nameAr: 'رفعة رومانية', nameEn: 'Romanian Deadlift',
    primary: ['hamstrings_glutes'], secondary: ['upper_back_lats'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'الحركة من الحوض للخلف، والبار قريب من رجولك.',
    aliases: ['رومانية', 'روماني', 'rdl', 'ديدلفت'],
  ),
  Exercise(
    id: 'e11', nameAr: 'دفع أرجل', nameEn: 'Leg Press',
    primary: ['quads'], secondary: ['hamstrings_glutes'],
    videoMaleUrl: _demoVideo, videoFemaleUrl: _demoVideo,
    safetyCue: 'لا تقفل الركبة في الأعلى، وأسفل ظهرك ملاصق للمقعد.',
    aliases: ['دفع ارجل', 'ليق بريس', 'leg press', 'مكبس'],
  ),
];

List<ProgramItem> demoProgram() => [
      ProgramItem(id: 'p1', exercise: demoExercises[0], sets: 4, reps: '8-10', weightKg: 80),
      ProgramItem(id: 'p2', exercise: demoExercises[1], sets: 3, reps: '10-12', weightKg: 28),
      ProgramItem(id: 'p3', exercise: demoExercises[4], sets: 3, reps: '8-10', weightKg: 40),
      ProgramItem(id: 'p4', exercise: demoExercises[7], sets: 3, reps: '12-15', weightKg: 25),
      ProgramItem(id: 'p5', exercise: demoExercises[8], sets: 5, reps: '6-8', weightKg: 100, dayIndex: 1),
      ProgramItem(id: 'p6', exercise: demoExercises[10], sets: 4, reps: '10-12', weightKg: 180, dayIndex: 1),
      ProgramItem(id: 'p7', exercise: demoExercises[9], sets: 4, reps: '8-10', weightKg: 90, dayIndex: 1),
      ProgramItem(id: 'p8', exercise: demoExercises[2], sets: 4, reps: '10-12', weightKg: 60, dayIndex: 2),
      ProgramItem(id: 'p9', exercise: demoExercises[3], sets: 4, reps: '8-10', weightKg: 70, dayIndex: 2),
      ProgramItem(id: 'p10', exercise: demoExercises[6], sets: 3, reps: '10-12', weightKg: 14, dayIndex: 2),
    ];

List<WorkItem> toWorkItems(Iterable<ProgramItem> items) => items
    .map((p) => WorkItem(sets: p.sets, primary: p.exercise.primary, secondary: p.exercise.secondary))
    .toList();
