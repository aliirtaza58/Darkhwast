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

  Draft get _now => state.value ?? const Draft();

  Future<void> answer(String key, Object? value) {
    final now = _now;
    return _save(
      Draft(
        answers: {...now.answers, key: value},
        pending: {...now.pending}..remove(key),
        ticks: now.ticks,
        step: now.step,
      ),
    );
  }

  // "Pata nahi / Baad mein": the question stays open and the check report asks again.
  Future<void> later(String key) {
    final now = _now;
    return _save(
      Draft(
        answers: {...now.answers}..remove(key),
        pending: {...now.pending, key},
        ticks: now.ticks,
        step: now.step,
      ),
    );
  }

  Future<void> tick(String key, bool done) {
    final now = _now;
    final ticks = {...now.ticks};
    done ? ticks.add(key) : ticks.remove(key);
    return _save(
      Draft(
        answers: now.answers,
        pending: now.pending,
        ticks: ticks,
        step: now.step,
      ),
    );
  }

  Future<void> goTo(int step) {
    final now = _now;
    if (now.step == step) return Future.value();
    return _save(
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
