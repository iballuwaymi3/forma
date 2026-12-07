import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'theme.dart';

/// زر ميكروفون: يسمع بالعربي ويرجّع النص.
class VoiceInputButton extends StatefulWidget {
  const VoiceInputButton({super.key, required this.onText, this.label = 'اضغط وتكلّم'});
  final ValueChanged<String> onText;
  final String label;

  @override
  State<VoiceInputButton> createState() => _VoiceInputButtonState();
}

class _VoiceInputButtonState extends State<VoiceInputButton> {
  final _stt = SpeechToText();
  bool _ready = false;
  bool _listening = false;
  String _partial = '';

  Future<void> _toggle() async {
    if (_listening) {
      await _stt.stop();
      setState(() => _listening = false);
      return;
    }
    if (!_ready) {
      _ready = await _stt.initialize(onStatus: (s) {
        if ((s == 'done' || s == 'notListening') && mounted) setState(() => _listening = false);
      });
      if (!_ready) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('التعرّف على الصوت غير متاح. تأكد من صلاحية الميكروفون')));
        }
        return;
      }
    }
    setState(() {
      _listening = true;
      _partial = '';
    });
    await _stt.listen(
      localeId: 'ar_SA',
      onResult: (r) {
        setState(() => _partial = r.recognizedWords);
        if (r.finalResult && r.recognizedWords.isNotEmpty) widget.onText(r.recognizedWords);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: _listening ? FormaColors.danger : FormaColors.emerald,
          minimumSize: const Size(200, 48),
        ),
        onPressed: _toggle,
        icon: Icon(_listening ? Icons.stop : Icons.mic),
        label: Text(_listening ? 'إيقاف' : widget.label),
      ),
      if (_partial.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_partial, textAlign: TextAlign.center, style: const TextStyle(color: FormaColors.textSecondary)),
        ),
    ]);
  }
}
