import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'coach_button.dart';
import 'shell.dart';

/// تطوري: صور الزوايا الثلاث مع طمس الوجه داخل الجهاز + قراءة ورقة InBody
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, this.api, required this.state});
  final FormaApi? api;
  final TraineeState state;
  bool get archived => state.archived;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final _picker = ImagePicker();
  final Map<String, String> _photos = {};
  final List<InBodyScan> _inbody = [...demoInBody];
  bool _blurFaces = true;
  String? _busyAngle;
  bool _scanning = false;

  bool get _live => widget.api != null && widget.api!.isLoggedIn;

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<ImageSource?> _askSource() => showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: FormaColors.card,
        builder: (c) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('الكاميرا'),
                onTap: () => Navigator.pop(c, ImageSource.camera)),
            ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('الصور'),
                onTap: () => Navigator.pop(c, ImageSource.gallery)),
          ]),
        ),
      );

  // ───── صور التطور ─────
  Future<void> _capture(String angle) async {
    final source = await _askSource();
    if (source == null) return;
    final x = await _picker.pickImage(source: source, imageQuality: 90, maxWidth: 1600);
    if (x == null) return;
    setState(() => _busyAngle = angle);
    try {
      var path = x.path;
      var faces = 0;
      if (_blurFaces) {
        final r = await blurFacesOnDevice(path);
        path = r.path;
        faces = r.faces;
      }
      setState(() => _photos[angle] = path);
      if (_live) {
        await widget.api!.uploadPhoto(angle: angle, filePath: path, faceBlurred: _blurFaces);
      }
      if (_blurFaces) _snack(faces == 0 ? 'ما لقيت وجه في الصورة' : 'تم طمس $faces وجه داخل جهازك قبل الرفع');
    } catch (e) {
      _snack('صار خطأ: $e');
    } finally {
      if (mounted) setState(() => _busyAngle = null);
    }
  }

  // ───── InBody ─────
  Future<void> _scanInBody() async {
    final source = await _askSource();
    if (source == null) return;
    final x = await _picker.pickImage(source: source, imageQuality: 95);
    if (x == null) return;
    setState(() => _scanning = true);
    InBodyScan parsed;
    try {
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final text = await recognizer.processImage(InputImage.fromFilePath(x.path));
      await recognizer.close();
      parsed = parseInBodyText(text.text);
    } catch (e) {
      parsed = InBodyScan(date: DateTime.now());
      _snack('ما قدرت أقرأ الورقة، عبّي الأرقام بيدك');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
    if (!mounted) return;
    final confirmed = await showDialog<InBodyScan>(
      context: context,
      builder: (_) => _InBodyConfirmDialog(initial: parsed),
    );
    if (confirmed == null) return;
    setState(() => _inbody.add(confirmed));
    if (_live) {
      try {
        await widget.api!.saveInBody(confirmed);
      } catch (_) {
        _snack('تعذّر حفظ القراءة في السيرفر');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _inbody.isNotEmpty ? _inbody.last : null;
    final first = _inbody.isNotEmpty ? _inbody.first : null;
    return Scaffold(
      appBar: AppBar(title: const Text('تطوري'), actions: coachActions(context, api: widget.api, state: widget.state)),
      body: ListView(padding: const EdgeInsets.all(8), children: [
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('صور هذا الأسبوع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ),
        Row(
          children: photoAnglesAr.entries.map((e) {
            final path = _photos[e.key];
            return Expanded(
              child: GestureDetector(
                onTap: (_busyAngle == null && !widget.archived) ? () => _capture(e.key) : null,
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Container(
                    margin: const EdgeInsets.all(4),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: FormaColors.cardRaised,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: path != null ? FormaColors.emerald : Colors.transparent),
                    ),
                    child: _busyAngle == e.key
                        ? const Center(child: CircularProgressIndicator())
                        : path != null
                            ? Image.file(File(path), fit: BoxFit.cover)
                            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                const Icon(Icons.add_a_photo, color: FormaColors.textSecondary),
                                const SizedBox(height: 6),
                                Text(e.value),
                              ]),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        SwitchListTile(
          value: _blurFaces,
          onChanged: widget.archived ? null : (v) => setState(() => _blurFaces = v),
          title: const Text('طمس الوجه تلقائياً'),
          subtitle: const Text('يتم داخل جوالك قبل الرفع، وما تطلع صورة وجهك من الجهاز',
              style: TextStyle(color: FormaColors.textSecondary, fontSize: 12)),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            const Expanded(child: Text('InBody', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
            FilledButton.icon(
              onPressed: (_scanning || widget.archived) ? null : _scanInBody,
              icon: _scanning
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.document_scanner),
              label: const Text('صوّر الورقة'),
            ),
          ]),
        ),
        if (last != null && first != null)
          Row(children: [
            _Stat('الوزن', '${last.weightKg ?? '-'} كغ', _d(last.weightKg, first.weightKg), lowerIsBetter: true),
            _Stat('العضل', '${last.muscleMassKg ?? '-'} كغ', _d(last.muscleMassKg, first.muscleMassKg)),
            _Stat('الدهون', '${last.bodyFatPct ?? '-'}%', _d(last.bodyFatPct, first.bodyFatPct), lowerIsBetter: true),
          ]),
        ..._inbody.reversed.map((s) => Card(
              child: ListTile(
                leading: const Icon(Icons.monitor_weight_outlined),
                title: Text('${s.date.year}/${s.date.month}/${s.date.day}'),
                subtitle: Text(
                  'وزن ${s.weightKg ?? '-'} · عضل ${s.muscleMassKg ?? '-'} · دهون ${s.bodyFatPct ?? '-'}%',
                  style: const TextStyle(color: FormaColors.textSecondary),
                ),
              ),
            )),
      ]),
    );
  }

  static double? _d(double? a, double? b) => (a == null || b == null) ? null : a - b;
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.delta, {this.lowerIsBetter = false});
  final String label;
  final String value;
  final double? delta;
  final bool lowerIsBetter;

  @override
  Widget build(BuildContext context) {
    final d = delta;
    final good = d == null || (lowerIsBetter ? d <= 0 : d >= 0);
    return Expanded(
      child: Card(
        margin: const EdgeInsets.all(4),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Text(label, style: const TextStyle(color: FormaColors.textSecondary)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
            if (d != null)
              Text('${d >= 0 ? '+' : ''}${d.toStringAsFixed(1)}',
                  style: TextStyle(color: good ? FormaColors.emerald : FormaColors.danger, fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}

class _InBodyConfirmDialog extends StatefulWidget {
  const _InBodyConfirmDialog({required this.initial});
  final InBodyScan initial;

  @override
  State<_InBodyConfirmDialog> createState() => _InBodyConfirmDialogState();
}

class _InBodyConfirmDialogState extends State<_InBodyConfirmDialog> {
  late final _w = TextEditingController(text: widget.initial.weightKg?.toString() ?? '');
  late final _m = TextEditingController(text: widget.initial.muscleMassKg?.toString() ?? '');
  late final _f = TextEditingController(text: widget.initial.bodyFatPct?.toString() ?? '');

  @override
  void dispose() {
    _w.dispose();
    _m.dispose();
    _f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration d(String l) => InputDecoration(labelText: l);
    const kb = TextInputType.numberWithOptions(decimal: true);
    return AlertDialog(
      title: const Text('تأكد من الأرقام'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: _w, keyboardType: kb, decoration: d('الوزن (كغ)')),
        TextField(controller: _m, keyboardType: kb, decoration: d('الكتلة العضلية SMM (كغ)')),
        TextField(controller: _f, keyboardType: kb, decoration: d('نسبة الدهون PBF (%)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            InBodyScan(
              date: widget.initial.date,
              weightKg: double.tryParse(_w.text),
              muscleMassKg: double.tryParse(_m.text),
              bodyFatPct: double.tryParse(_f.text),
            ),
          ),
          child: const Text('احفظ'),
        ),
      ],
    );
  }
}

/// يطمس الوجوه داخل الجهاز (ML Kit) ويرجّع مسار صورة جديدة.
Future<({String path, int faces})> blurFacesOnDevice(String inputPath) async {
  final bytes = await File(inputPath).readAsBytes();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return (path: inputPath, faces: 0);
  final image = img.bakeOrientation(decoded); // نثبّت الاتجاه عشان إحداثيات الوجه تطابق

  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final baked = File('${dir.path}/forma_baked_$stamp.jpg');
  await baked.writeAsBytes(img.encodeJpg(image, quality: 92));

  final detector = FaceDetector(options: FaceDetectorOptions(performanceMode: FaceDetectorMode.accurate));
  final faces = await detector.processImage(InputImage.fromFilePath(baked.path));
  await detector.close();

  for (final f in faces) {
    final b = f.boundingBox;
    final pad = b.width * 0.3;
    final x = math.max(0, (b.left - pad).floor());
    final y = math.max(0, (b.top - pad).floor());
    final w = math.min(image.width - x, (b.width + pad * 2).ceil());
    final h = math.min(image.height - y, (b.height + pad * 2).ceil());
    if (w <= 0 || h <= 0) continue;
    var crop = img.copyCrop(image, x: x, y: y, width: w, height: h);
    crop = img.pixelate(crop, size: math.max(8, w ~/ 8));
    crop = img.gaussianBlur(crop, radius: 8);
    img.compositeImage(image, crop, dstX: x, dstY: y);
  }

  final out = File('${dir.path}/forma_blurred_$stamp.jpg');
  await out.writeAsBytes(img.encodeJpg(image, quality: 88));
  try {
    await baked.delete();
  } catch (_) {}
  return (path: out.path, faces: faces.length);
}
