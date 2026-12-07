import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../letter.dart';
import '../ltr_numbers.dart';
import '../services/pdf.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import '../workflow.dart';

// 11 Preview and Edit: the formal Urdu letter, its meaning, and the PDF.
class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({super.key, required this.workflowId});

  final String workflowId;

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  bool _meaning = false;
  bool _editing = false;
  bool _busy = false;

  Future<void> _edit(LetterPart part) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: part.urdu);
    final draft = ref.read(draftProvider(widget.workflowId).notifier);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.editTitle),
        content: TextField(
          controller: controller,
          maxLines: 8,
          minLines: 3,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontFamily: nastaliq, fontSize: 16, height: 2),
        ),
        actions: [
          if (part.meaning == null)
            TextButton(
              onPressed: () => Navigator.pop(context, ''),
              child: Text(l10n.undoEdit),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.back),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    if (result == null) return;
    // an empty text brings back the template paragraph
    await draft.answer(editKey(part.key), result.isEmpty ? null : result);
  }

  Future<void> _pdf(List<LetterPart> parts, bool share) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final maker = ref.read(pdfProvider);
    setState(() => _busy = true);
    try {
      final Uint8List? bytes = await maker.make(parts);
      if (bytes == null) throw Exception('no pdf');
      share ? await maker.share(bytes) : await maker.save(bytes);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.pdfFailed)));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final workflow = ref.watch(workflowProvider(widget.workflowId)).value;
    final draft = ref.watch(draftProvider(widget.workflowId)).value;
    final profile = ref.watch(profileProvider).value;
    if (workflow == null || draft == null || profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final parts = buildLetter(
      workflow: workflow,
      draft: draft,
      profile: profile,
      language: language,
      now: DateTime.now(),
    );

    Widget segment(String label, bool selected, bool meaning) => Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: () => setState(() => _meaning = meaning),
          borderRadius: BorderRadius.circular(9),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : null,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: text.labelLarge!.copyWith(
                color: selected ? AppColors.card : AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );

    return AppPage(
      title: l10n.previewTitle,
      trailing: SpeakerButton(
        text: l10n.previewTitle,
        onPressed: () => ref
            .read(speakerProvider)
            .speak(parts.map((p) => p.urdu).join('۔ '), english: false),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s1,
        children: [
          DarkhwastButton(
            label: _busy ? l10n.makingPdf : l10n.makePdf,
            icon: LucideIcons.download,
            onPressed: _busy ? null : () => _pdf(parts, false),
          ),
          DarkhwastButton.secondary(
            label: l10n.sharePdf,
            icon: LucideIcons.share2,
            onPressed: _busy ? null : () => _pdf(parts, true),
          ),
        ],
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: Row(
            children: [
              segment(l10n.formalUrdu, !_meaning, false),
              segment(l10n.withMeaning, _meaning, true),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              for (final part in parts)
                InkWell(
                  onTap: _editing ? () => _edit(part) : null,
                  child: Container(
                    padding: _editing ? const EdgeInsets.all(6) : null,
                    decoration: _editing
                        ? BoxDecoration(
                            border: Border.all(color: AppColors.primary),
                            borderRadius: BorderRadius.circular(6),
                          )
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          ltrNumbers(part.urdu),
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontFamily: nastaliq,
                            fontSize: 15,
                            height: 2.1,
                            color: AppColors.ink,
                          ),
                        ),
                        if (_meaning)
                          Text(
                            part.meaning ?? l10n.edited,
                            textDirection: TextDirection.ltr,
                            style: text.bodySmall!.copyWith(
                              fontFamily: inter,
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.attentionTint,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            spacing: 10,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                LucideIcons.info,
                size: 20,
                color: AppColors.attention,
              ),
              Expanded(
                child: Text(
                  '${l10n.ownWordsNote}\n${l10n.notLegalAdvice}',
                  style: text.bodySmall,
                ),
              ),
            ],
          ),
        ),
        if (_editing) Text(l10n.tapToEdit, style: text.bodySmall),
        TextButton.icon(
          onPressed: () => setState(() => _editing = !_editing),
          icon: Icon(_editing ? LucideIcons.check : LucideIcons.pen, size: 18),
          label: Text(_editing ? l10n.editDone : l10n.editLink),
        ),
        TextButton(
          onPressed: () => context.push('/apply/${widget.workflowId}/submit'),
          child: Text(l10n.nextSubmit),
        ),
      ],
    );
  }
}
