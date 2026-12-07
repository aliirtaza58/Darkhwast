import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../number_parser.dart';
import '../services/speaker.dart';
import '../services/voice.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import '../workflow.dart';

// 08 Voice Input, with 19 (voice error) as its error state.
// Gives the confirmed text back to the question page. Nothing is saved here.
class VoiceScreen extends ConsumerStatefulWidget {
  const VoiceScreen({
    super.key,
    required this.workflowId,
    required this.number,
  });

  final String workflowId;
  final int number;

  @override
  ConsumerState<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends ConsumerState<VoiceScreen> {
  final _words = TextEditingController();
  late final Voice _voice = ref.read(voiceProvider);
  bool _listening = false;
  VoiceError? _error;
  double _level = 0;

  @override
  void initState() {
    super.initState();
    // the user already pressed "speak" on the question page
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _voice.cancel();
    _words.dispose();
    super.dispose();
  }

  Future<Question?> _question() async {
    final workflow = await ref.read(workflowProvider(widget.workflowId).future);
    final draft = await ref.read(draftProvider(widget.workflowId).future);
    final questions = workflow.visibleQuestions(draft.answers);
    return questions[widget.number.clamp(1, questions.length) - 1];
  }

  Future<void> _start() async {
    final question = await _question();
    if (!mounted) return;
    setState(() {
      _listening = true;
      _error = null;
      _words.text = '';
    });
    await _voice.listen(
      english: ref.read(languageProvider) == english,
      onWords: (words, done) {
        if (!mounted) return;
        setState(() {
          _words.text = _numbers(words, question);
          if (done) _listening = false;
          if (done && words.trim().isEmpty) _error = VoiceError.notUnderstood;
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _error = error;
        });
      },
      onLevel: (level) {
        if (mounted) setState(() => _level = level);
      },
    );
  }

  // spoken number words become digits for number questions
  String _numbers(String words, Question? question) {
    if (question?.validate == 'lesco_ref') return spokenDigits(words) ?? words;
    if (question?.type == 'amount') {
      return spokenAmount(words)?.toString() ?? words;
    }
    return words;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = _error;
    if (error != null) return _errorPage(l10n, error);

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
    final label = pick(question.label, language);
    final heard = _words.text.trim().isNotEmpty;

    return AppPage(
      title: l10n.voiceTitle,
      bottom: Row(
        spacing: 12,
        children: [
          Expanded(
            child: DarkhwastButton.secondary(
              label: l10n.sayAgain,
              onPressed: _listening ? null : _start,
            ),
          ),
          Expanded(
            child: DarkhwastButton(
              label: l10n.okay,
              onPressed: heard && !_listening
                  ? () => context.pop(_words.text.trim())
                  : null,
            ),
          ),
        ],
      ),
      children: [
        Text(
          ltrNumbers(l10n.questionOf(number, questions.length)),
          style: text.labelLarge!.copyWith(color: AppColors.muted),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: Text(label, style: text.titleLarge)),
            SpeakerButton(
              text: label,
              onPressed: () => readAloudText(ref, question.label),
            ),
          ],
        ),
        Center(
          child: Semantics(
            button: true,
            label: _listening ? l10n.tapToStop : l10n.tapToSpeak,
            excludeSemantics: true,
            child: InkWell(
              onTap: _listening ? _voice.stop : _start,
              customBorder: const CircleBorder(),
              child: Container(
                width: 168,
                height: 168,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: _listening ? AppColors.primary : AppColors.muted,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.mic,
                    size: 48,
                    color: AppColors.card,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_listening) _wave(),
        Text(
          _listening ? l10n.listening : l10n.tapToSpeak,
          textAlign: TextAlign.center,
          style: text.titleMedium!.copyWith(color: AppColors.primary),
        ),
        if (_listening)
          Text(
            l10n.tapToStop,
            textAlign: TextAlign.center,
            style: text.bodySmall!.copyWith(color: AppColors.muted),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                l10n.youSaid,
                style: text.bodySmall!.copyWith(color: AppColors.muted),
              ),
              TextField(
                controller: _words,
                minLines: 2,
                maxLines: 6,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(hintText: l10n.editHint),
              ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            const Icon(LucideIcons.lock, size: 18, color: AppColors.muted),
            Expanded(
              child: Text(
                l10n.voicePrivacy,
                style: text.bodySmall!.copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // bars that grow with the loudness of the voice
  Widget _wave() {
    const shape = [0.3, 0.6, 0.9, 0.5, 1.0, 0.7, 0.4, 0.8, 0.5, 0.3];
    final strength = (_level.clamp(0, 10) + 2) / 12;
    return ExcludeSemantics(
      child: SizedBox(
        height: 40,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 5,
          children: [
            for (final part in shape)
              Container(
                width: 5,
                height: 6 + 34 * part * strength,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // 19 Voice or Connection Error
  Widget _errorPage(AppLocalizations l10n, VoiceError error) {
    final text = Theme.of(context).textTheme;
    final (title, hint) = switch (error) {
      VoiceError.noPermission => (
        l10n.noMicPermission,
        l10n.noMicPermissionHint,
      ),
      VoiceError.notAvailable => (
        l10n.voiceUnavailable,
        l10n.voiceUnavailableHint,
      ),
      _ => (l10n.notUnderstood, l10n.notUnderstoodHint),
    };
    final canRetry = error != VoiceError.notAvailable;

    return AppPage(
      title: l10n.voiceTitle,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          if (canRetry)
            DarkhwastButton(label: l10n.sayAgain, onPressed: _start),
          canRetry
              ? DarkhwastButton.secondary(
                  label: l10n.typeInstead,
                  onPressed: () => context.pop(),
                )
              : DarkhwastButton(
                  label: l10n.typeInstead,
                  onPressed: () => context.pop(),
                ),
        ],
      ),
      children: [
        const SizedBox(height: 40),
        Center(
          child: Container(
            width: 128,
            height: 128,
            decoration: const BoxDecoration(
              color: AppColors.attentionTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.micOff,
              size: 56,
              color: AppColors.attention,
            ),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              Flexible(child: Text(title, style: text.headlineMedium)),
              SpeakerButton(
                text: title,
                onPressed: () => readAloud(
                  ref,
                  (t) => switch (error) {
                    VoiceError.noPermission =>
                      '${t.noMicPermission}۔ ${t.noMicPermissionHint}',
                    VoiceError.notAvailable =>
                      '${t.voiceUnavailable}۔ ${t.voiceUnavailableHint}',
                    _ => '${t.notUnderstood}۔ ${t.notUnderstoodHint}',
                  },
                ),
              ),
            ],
          ),
        ),
        Text(
          hint,
          textAlign: TextAlign.center,
          style: text.bodyLarge!.copyWith(color: AppColors.muted),
        ),
        if (error == VoiceError.noInternet || error == VoiceError.notUnderstood)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              spacing: 10,
              children: [
                const Icon(
                  LucideIcons.wifiOff,
                  size: 20,
                  color: AppColors.muted,
                ),
                Expanded(
                  child: Text(l10n.voiceNoInternet, style: text.bodySmall),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
