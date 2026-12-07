import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../check.dart';
import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import '../workflow.dart';

// 07 Guided Question: one question per screen, read from the workflow file.
class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({
    super.key,
    required this.workflowId,
    required this.number,
    this.fixing = false,
  });

  final String workflowId;
  final int number;
  // opened from the check report, so go back there after the answer
  final bool fixing;

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen> {
  final _text = TextEditingController();
  Object? _choice;
  String? _filledKey;
  Object? _filledValue;
  bool _needAnswer = false;
  bool _busy = false;

  DraftNotifier get _draft =>
      ref.read(draftProvider(widget.workflowId).notifier);

  @override
  void initState() {
    super.initState();
    // remember the question, so the app opens here again after a restart
    if (!widget.fixing) _draft.goTo(widget.number);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _move(Workflow workflow, Future<void> Function() save) async {
    setState(() => _busy = true);
    await save();
    if (!mounted) return;
    setState(() => _busy = false);
    if (widget.fixing) {
      context.pop();
      return;
    }
    final draft = await ref.read(draftProvider(widget.workflowId).future);
    final total = workflow.visibleQuestions(draft.answers).length;
    if (!mounted) return;
    final base = '/apply/${widget.workflowId}';
    context.push(
      widget.number < total ? '$base/q/${widget.number + 1}' : '$base/docs',
    );
  }

  // the voice page gives back the words the user confirmed, or null
  Future<void> _speak(int number) async {
    final said = await context.push<String>(
      '/apply/${widget.workflowId}/q/$number/voice',
    );
    if (said == null || !mounted) return;
    setState(() {
      _text.text = said;
      _needAnswer = false;
    });
  }

  void _next(Workflow workflow, Question question) {
    final value = question.type == 'month' || question.type == 'yesNo'
        ? _choice
        : _text.text.trim();
    if ((value == null || value == '') && question.required) {
      setState(() => _needAnswer = true);
      return;
    }
    _move(workflow, () => _draft.answer(question.key, value));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final workflow = ref.watch(workflowProvider(widget.workflowId)).value;
    final draft = ref.watch(draftProvider(widget.workflowId)).value;
    if (workflow == null || draft == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final questions = workflow.visibleQuestions(draft.answers);
    final number = widget.number.clamp(1, questions.length);
    final question = questions[number - 1];
    // refill when the saved answer changed on another page, such as a fix
    // from the check report. Typing does not save, so it is not wiped.
    final saved = draft.answers[question.key];
    if (question.key != _filledKey || saved != _filledValue) {
      _filledKey = question.key;
      _filledValue = saved;
      _choice = saved;
      _text.text = saved is String ? saved : '';
    }
    final label = pick(question.label, language);
    final help = pick(question.help, language);

    return AppPage(
      title: pick(workflow.shortTitle, language),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DarkhwastButton(
            label: l10n.nextQuestion,
            onPressed: _busy ? null : () => _next(workflow, question),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _move(workflow, () => _draft.later(question.key)),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size.fromHeight(44),
              textStyle: text.labelLarge,
            ),
            child: Text(l10n.later),
          ),
        ],
      ),
      children: [
        Text(
          ltrNumbers(l10n.questionOf(number, questions.length)),
          style: text.labelLarge!.copyWith(color: AppColors.muted),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: number / questions.length,
            minHeight: 8,
            color: AppColors.primary,
            backgroundColor: AppColors.border,
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: Text(label, style: text.headlineMedium)),
            SpeakerButton(
              text: label,
              onPressed: () => readAloudText(ref, question.label),
            ),
          ],
        ),
        if (question.hint == 'bill_ref') _BillHint(help: help),
        _input(question, l10n, language),
        if (question.voice) ...[
          Row(
            spacing: 12,
            children: [
              const Expanded(child: Divider(color: AppColors.border)),
              Text(
                l10n.or,
                style: text.labelLarge!.copyWith(color: AppColors.muted),
              ),
              const Expanded(child: Divider(color: AppColors.border)),
            ],
          ),
          DarkhwastButton.secondary(
            label: l10n.speakButton,
            icon: LucideIcons.mic,
            onPressed: _busy ? null : () => _speak(number),
          ),
        ],
        if (help.isNotEmpty && question.hint == null)
          Text(help, style: text.bodySmall!.copyWith(color: AppColors.muted)),
        if (_needAnswer)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.answerNeeded,
              style: text.bodyLarge!.copyWith(color: AppColors.attention),
            ),
          ),
      ],
    );
  }

  Widget _input(Question question, AppLocalizations l10n, Locale language) {
    final text = Theme.of(context).textTheme;
    void changed() => setState(() => _needAnswer = false);

    switch (question.type) {
      case 'yesNo':
        return Column(
          spacing: 12,
          children: [
            for (final (value, name) in [(true, l10n.yes), (false, l10n.no)])
              _ChoiceCard(
                label: name,
                chosen: _choice == value,
                onTap: () {
                  _choice = value;
                  changed();
                },
              ),
          ],
        );
      case 'month':
        final now = DateTime.now();
        final months = [
          for (var i = 0; i < 12; i++)
            DateTime(now.year, now.month - i).toString().substring(0, 7),
        ];
        // keep an older saved month visible instead of hiding it
        final chosen = _choice;
        if (chosen is String && !months.contains(chosen)) months.add(chosen);
        return Semantics(
          label: pick(question.label, language),
          child: DropdownButtonFormField<String>(
            initialValue: months.contains(_choice) ? _choice as String : null,
            isExpanded: true,
            itemHeight: null,
            hint: Text(l10n.chooseMonth),
            style: text.bodyLarge,
            items: [
              for (final month in months)
                DropdownMenuItem(
                  value: month,
                  child: Text(ltrNumbers(monthName(month, language))),
                ),
            ],
            onChanged: (month) {
              _choice = month;
              changed();
            },
          ),
        );
      default:
        final long = question.type == 'longText';
        final numbers = question.type == 'amount' || question.type == 'text';
        final field = TextField(
          controller: _text,
          onChanged: (_) => changed(),
          minLines: long ? 4 : 1,
          maxLines: long ? 8 : 1,
          keyboardType: question.type == 'amount'
              ? TextInputType.number
              : long
              ? TextInputType.multiline
              : TextInputType.text,
          textCapitalization: question.type == 'text'
              ? TextCapitalization.characters
              : TextCapitalization.sentences,
          style: numbers ? text.bodyLarge!.copyWith(fontFamily: inter) : null,
          decoration: InputDecoration(
            labelText: l10n.write,
            hintText: pick(question.placeholder, language),
            hintStyle: numbers
                ? const TextStyle(
                    fontFamily: inter,
                    fontFamilyFallback: [nastaliq],
                  )
                : null,
            prefixText: question.type == 'amount' ? 'Rs  ' : null,
          ),
        );
        // numbers read left to right in every language
        return numbers
            ? Directionality(textDirection: TextDirection.ltr, child: field)
            : field;
    }
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.label,
    required this.chosen,
    required this.onTap,
  });

  final String label;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: chosen,
      button: true,
      child: Material(
        color: chosen ? AppColors.primaryTint : AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: chosen ? AppColors.primary : AppColors.border,
            width: chosen ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Icon(
                  chosen ? LucideIcons.circleCheckBig : LucideIcons.circle,
                  color: chosen ? AppColors.primary : AppColors.muted,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// A drawn bill with the reference number marked, so users know where to look.
class _BillHint extends StatelessWidget {
  const _BillHint({required this.help});

  final String help;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    Widget line(double width) => Container(
      width: width,
      height: 6,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(3),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              const Icon(LucideIcons.image, size: 20, color: AppColors.primary),
              Text(
                l10n.lookHere,
                style: text.labelLarge!.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          ExcludeSemantics(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      // shrinks on narrow screens and with large text
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 2.5,
                            ),
                          ),
                          child: const Text(
                            'REF: 12 11253 ...',
                            style: TextStyle(
                              fontFamily: inter,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    line(90),
                    line(130),
                    line(70),
                  ],
                ),
              ),
            ),
          ),
          Text(
            ltrNumbers(help),
            style: text.bodySmall!.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
