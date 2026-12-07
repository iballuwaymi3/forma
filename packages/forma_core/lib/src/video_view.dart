import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'exercises.dart';
import 'muscle_engine.dart';
import 'theme.dart';

/// مشغّل فيديو التمرين مع اختيار النسخة الرجالية/النسائية
class ExerciseVideo extends StatefulWidget {
  const ExerciseVideo({super.key, required this.url});
  final String? url;

  @override
  State<ExerciseVideo> createState() => _ExerciseVideoState();
}

class _ExerciseVideoState extends State<ExerciseVideo> {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(ExerciseVideo old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _c?.dispose();
      _c = null;
      _failed = false;
      _init();
    }
  }

  Future<void> _init() async {
    final url = widget.url;
    if (url == null) return;
    final c = VideoPlayerController.networkUrl(Uri.parse(url));
    _c = c;
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.play();
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    Widget child;
    if (widget.url == null) {
      child = const Text('الفيديو غير متوفر بعد', style: TextStyle(color: FormaColors.textSecondary));
    } else if (_failed) {
      child = const Text('تعذّر تشغيل الفيديو', style: TextStyle(color: FormaColors.danger));
    } else if (c == null || !c.value.isInitialized) {
      child = const CircularProgressIndicator();
    } else {
      return GestureDetector(
        onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
        ),
      );
    }
    return Container(
      height: 200,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: FormaColors.cardRaised, borderRadius: BorderRadius.circular(16)),
      child: child,
    );
  }
}

/// صفحة تفاصيل التمرين: الفيديو + العضلات + تعليمات الأمان
class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exercise, this.female = false, this.item});
  final Exercise exercise;
  final bool female;
  final ProgramItem? item;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  late bool _female = widget.female;

  @override
  Widget build(BuildContext context) {
    final ex = widget.exercise;
    return Scaffold(
      appBar: AppBar(title: Text(ex.nameAr)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ExerciseVideo(url: ex.videoFor(female: _female)),
        const SizedBox(height: 12),
        Center(
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('رجالي')),
              ButtonSegment(value: true, label: Text('نسائي')),
            ],
            selected: {_female},
            onSelectionChanged: (s) => setState(() => _female = s.first),
          ),
        ),
        if (widget.item != null) ...[
          const SizedBox(height: 16),
          Text(widget.item!.summaryAr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
        const SizedBox(height: 16),
        _MuscleChips(title: 'العضلات الأساسية (1.0x)', muscles: ex.primary, color: FormaColors.emerald),
        const SizedBox(height: 8),
        if (ex.secondary.isNotEmpty)
          _MuscleChips(title: 'العضلات المساعدة (0.5x)', muscles: ex.secondary, color: FormaColors.amber),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          color: FormaColors.danger.withValues(alpha: 0.12),
          child: ListTile(
            leading: const Icon(Icons.health_and_safety, color: FormaColors.danger),
            title: const Text('تعليمات الأمان'),
            subtitle: Text(ex.safetyCue.isEmpty ? '—' : ex.safetyCue),
          ),
        ),
      ]),
    );
  }
}

class _MuscleChips extends StatelessWidget {
  const _MuscleChips({required this.title, required this.muscles, required this.color});
  final String title;
  final List<String> muscles;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: FormaColors.textSecondary)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: muscles
              .map((m) => Chip(
                    label: Text(muscleNamesAr[m] ?? m),
                    side: BorderSide(color: color),
                    backgroundColor: color.withValues(alpha: 0.12),
                  ))
              .toList(),
        ),
      ]);
}
