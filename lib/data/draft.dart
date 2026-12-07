import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database.dart';

// The answers of an unfinished application. Every change is saved at once,
// so nothing is lost if the app closes.
class Draft {
  const Draft({
    this.answers = const {},
    this.pending = const {},
    this.ticks = const {},
    this.step = 1,
  });

  final Map<String, Object?> answers;
  final Set<String> pending;
  final Set<String> ticks;
  final int step;
}

class DraftNotifier extends AsyncNotifier<Draft> {
  DraftNotifier(this.workflowId);

  final String workflowId;

  @override
  Future<Draft> build() async {
    final row = await ref.read(databaseProvider).draft(workflowId);
    if (row == null) return const Draft();
    return Draft(
      answers: Map<String, Object?>.from(jsonDecode(row.answers)),
      pending: Set<String>.from(jsonDecode(row.pending)),
      ticks: Set<String>.from(jsonDecode(row.ticks)),
      step: row.step,
    );
  }

  Future<void> _save(Draft draft) async {
    state = AsyncData(draft);
    await ref
        .read(databaseProvider)
        .saveDraft(
          DraftRow(
            workflowId: workflowId,
            answers: jsonEncode(draft.answers),
            pending: jsonEncode(draft.pending.toList()),
            ticks: jsonEncode(draft.ticks.toList()),
            step: draft.step,
            updatedAt: DateTime.now(),
          ),
        );
  }

  // Changing an answer drops edited letter paragraphs, which would be out of date.
  Map<String, Object?> _withoutEdits(Map<String, Object?> answers) => {
    for (final entry in answers.entries)
      if (!entry.key.startsWith('letter.')) entry.key: entry.value,
  };

  Future<void> answer(String key, Object? value) async {
    final now = await future;
    final kept = key.startsWith('letter.')
        ? now.answers
        : _withoutEdits(now.answers);
    await _save(
      Draft(
        answers: {...kept, key: value},
        pending: {...now.pending}..remove(key),
        ticks: now.ticks,
        step: now.step,
      ),
    );
  }

  // "Pata nahi / Baad mein": the question stays open and the check report asks again.
  Future<void> later(String key) async {
    final now = await future;
    await _save(
      Draft(
        answers: {...now.answers}..remove(key),
        pending: {...now.pending, key},
        ticks: now.ticks,
        step: now.step,
      ),
    );
  }

  Future<void> tick(String key, bool done) async {
    final now = await future;
    final ticks = {...now.ticks};
    done ? ticks.add(key) : ticks.remove(key);
    await _save(
      Draft(
        answers: _withoutEdits(now.answers),
        pending: now.pending,
        ticks: ticks,
        step: now.step,
      ),
    );
  }

  Future<void> goTo(int step) async {
    final now = await future;
    if (now.step == step) return;
    await _save(
      Draft(
        answers: now.answers,
        pending: now.pending,
        ticks: now.ticks,
        step: step,
      ),
    );
  }

  Future<void> clear() async {
    state = const AsyncData(Draft());
    await ref.read(databaseProvider).deleteDraft(workflowId);
  }
}

final draftProvider =
    AsyncNotifierProvider.family<DraftNotifier, Draft, String>(
      DraftNotifier.new,
    );

// True when the user has started this application and not finished it.
final hasDraftProvider = FutureProvider.family<bool, String>((ref, id) async {
  final draft = await ref.watch(draftProvider(id).future);
  return draft.answers.isNotEmpty || draft.pending.isNotEmpty;
});
