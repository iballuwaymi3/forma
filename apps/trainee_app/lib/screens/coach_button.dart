import 'package:flutter/material.dart';
import 'package:forma_core/forma_core.dart';

import 'coach_screen.dart';
import 'shell.dart';

/// زر "الكابتن" في أعلى كل الصفحات (يختفي في وضع الأرشيف)
List<Widget> coachActions(BuildContext context, {FormaApi? api, required TraineeState state}) {
  if (state.archived) return const [];
  return [
    Padding(
      padding: const EdgeInsetsDirectional.only(end: 12),
      child: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          backgroundColor: FormaColors.emerald.withValues(alpha: 0.18),
          foregroundColor: FormaColors.emerald,
          visualDensity: VisualDensity.compact,
        ),
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => CoachScreen(api: api, state: state))),
        icon: const Icon(Icons.support_agent),
        label: const Text('الكابتن'),
      ),
    ),
  ];
}
