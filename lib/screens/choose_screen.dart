import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/speaker_button.dart';
import '../widgets/tag.dart';
import '../workflow.dart';
import 'home_screen.dart';

// 06 Choose Application
class ChooseScreen extends ConsumerStatefulWidget {
  const ChooseScreen({super.key});

  @override
  ConsumerState<ChooseScreen> createState() => _ChooseScreenState();
}

class _ChooseScreenState extends ConsumerState<ChooseScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final draft = await ref.read(draftProvider(lescoWorkflow).future);
    if (mounted) context.push('/apply/$lescoWorkflow/q/${draft.step}');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final language = ref.watch(languageProvider);
    final workflow = ref.watch(workflowProvider(lescoWorkflow)).value;
    final query = _search.text.trim().toLowerCase();
    bool matches(String title) => title.toLowerCase().contains(query);

    final soon = [
      (LucideIcons.graduationCap, l10n.schoolFee),
      (LucideIcons.landmark, l10n.bankDeduction),
      (LucideIcons.idCard, l10n.cnicCorrection),
    ].where((item) => matches(item.$2)).toList();
    final title = workflow == null ? '' : pick(workflow.title, language);
    final showLesco = workflow != null && matches(title);
    final showGas = matches(l10n.gasBill);

    Widget group(String name) =>
        Text(name, style: text.labelLarge!.copyWith(color: AppColors.muted));

    return AppPage(
      title: l10n.chooseTitle,
      trailing: SpeakerButton(
        text: l10n.chooseTitle,
        onPressed: () => readAloud(ref, (t) => t.chooseTitle),
      ),
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: l10n.search,
            prefixIcon: const Icon(LucideIcons.search, size: 20),
          ),
        ),
        if (showLesco || showGas) group(l10n.groupUtility),
        if (showLesco)
          _WorkflowCard(
            icon: LucideIcons.zap,
            title: title,
            active: true,
            // generated code puts the placeholders in alphabetical order
            meta: l10n.minutes(workflow.minutes, workflow.office),
            onTap: _open,
          ),
        if (showGas)
          _WorkflowCard(
            icon: LucideIcons.flame,
            title: l10n.gasBill,
            active: false,
            meta: l10n.comingSoon,
          ),
        if (soon.isNotEmpty) group(l10n.groupOther),
        for (final (icon, name) in soon)
          _WorkflowCard(
            icon: icon,
            title: name,
            active: false,
            meta: l10n.comingSoon,
          ),
        if (!showLesco && !showGas && soon.isEmpty)
          Text(l10n.noResults, style: text.bodyLarge),
      ],
    );
  }
}

class _WorkflowCard extends StatelessWidget {
  const _WorkflowCard({
    required this.icon,
    required this.title,
    required this.active,
    required this.meta,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final bool active;
  final String meta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      button: active,
      enabled: active,
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: active ? AppColors.primary : AppColors.border,
            width: active ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              spacing: 14,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                  child: Icon(
                    icon,
                    color: active ? AppColors.card : AppColors.muted,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        title,
                        style: text.titleMedium!.copyWith(
                          color: active ? AppColors.ink : AppColors.muted,
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (active) Tag(l10n.ready, color: AppColors.primary),
                          active
                              ? Text(
                                  meta,
                                  style: text.bodySmall!.copyWith(
                                    color: AppColors.muted,
                                  ),
                                )
                              : Tag(meta, color: AppColors.muted),
                        ],
                      ),
                    ],
                  ),
                ),
                if (active)
                  Icon(
                    rtl ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                    color: AppColors.primary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
