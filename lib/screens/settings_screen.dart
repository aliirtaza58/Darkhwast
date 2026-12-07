import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../data/draft.dart';
import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../services/reminders.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/language_toggle.dart';
import '../widgets/speaker_button.dart';

// 16 Settings
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAllQuestion),
        content: Text(l10n.deleteAllHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.back),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.attention),
            child: Text(l10n.deleteConfirm),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(databaseProvider).deleteEverything();
    // each step runs even when one before it fails, so nothing is left behind
    try {
      await ref.read(remindersProvider).cancelAll();
    } catch (_) {}
    // the key stays, as the database is still open and now empty
    try {
      await ref.read(clearCacheProvider)();
    } catch (_) {}
    await ref.read(authProvider).deleteAccount();
    ref.invalidate(profileProvider);
    ref.invalidate(complaintsProvider);
    ref.invalidate(draftProvider);
    ref.invalidate(settingProvider);
    router.go('/welcome');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final readAloudOn = ref.watch(settingProvider('readAloud')).value != 'off';
    final slow = ref.watch(settingProvider('speechRate')).value == 'slow';
    final size = ref.watch(settingProvider('textSize')).value ?? 'normal';
    final sizes = {
      'normal': l10n.normal,
      'large': l10n.large,
      'larger': l10n.larger,
    };

    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        label,
        style: text.labelLarge!.copyWith(color: AppColors.muted),
      ),
    );

    Widget group(List<Widget> rows) => Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            rows[i],
          ],
        ],
      ),
    );

    Widget row(
      IconData icon,
      String label, {
      String? value,
      Widget? trailing,
      VoidCallback? onTap,
      Color color = AppColors.primary,
    }) => ListTile(
      minTileHeight: 56,
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: text.bodyLarge!.copyWith(
          color: color == AppColors.attention ? color : AppColors.ink,
        ),
      ),
      trailing:
          trailing ??
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              if (value != null)
                Text(
                  value,
                  style: text.labelLarge!.copyWith(color: AppColors.muted),
                ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? LucideIcons.chevronLeft
                    : LucideIcons.chevronRight,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ),
      onTap: onTap,
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l10n.navSettings, style: text.headlineSmall),
                ),
                SpeakerButton(
                  text: l10n.navSettings,
                  onPressed: () => readAloud(ref, (t) => t.navSettings),
                ),
              ],
            ),
            const SizedBox(height: 8),
            heading(l10n.languageAndVoice),
            const SizedBox(height: 8),
            group([
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Row(
                      spacing: 12,
                      children: [
                        const Icon(LucideIcons.globe, color: AppColors.primary),
                        Text(l10n.language, style: text.bodyLarge),
                      ],
                    ),
                    const LanguageToggle(),
                  ],
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  LucideIcons.volume2,
                  color: AppColors.primary,
                ),
                title: Text(l10n.readAloudSetting, style: text.bodyLarge),
                value: readAloudOn,
                onChanged: (on) => ref
                    .read(settingProvider('readAloud').notifier)
                    .set(on ? 'on' : 'off'),
              ),
              row(
                LucideIcons.gauge,
                l10n.speechRate,
                value: slow ? l10n.slow : l10n.normal,
                onTap: () => ref
                    .read(settingProvider('speechRate').notifier)
                    .set(slow ? 'normal' : 'slow'),
              ),
              row(
                LucideIcons.type,
                l10n.textSize,
                value: sizes[size],
                onTap: () {
                  final keys = sizes.keys.toList();
                  final next = keys[(keys.indexOf(size) + 1) % keys.length];
                  ref.read(settingProvider('textSize').notifier).set(next);
                },
              ),
            ]),
            heading(l10n.account),
            const SizedBox(height: 8),
            group([
              row(
                LucideIcons.user,
                l10n.myDetails,
                onTap: () => context.push('/profile/setup'),
              ),
            ]),
            heading(l10n.helpSection),
            const SizedBox(height: 8),
            group([
              row(
                LucideIcons.circleQuestionMark,
                l10n.helpTitle,
                onTap: () => context.push('/settings/help'),
              ),
              row(
                LucideIcons.trash2,
                l10n.deleteAll,
                color: AppColors.attention,
                onTap: () => _deleteAll(context, ref),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
