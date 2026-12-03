import 'package:material_ui/material_ui.dart';

import '../theme.dart';

// Pass a null onPressed to show the disabled version.
class DarkhwastButton extends StatelessWidget {
  const DarkhwastButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : secondary = false;

  const DarkhwastButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  }) : secondary = true;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: secondary ? AppColors.card : AppColors.primary,
        foregroundColor: secondary ? AppColors.primary : AppColors.card,
        disabledBackgroundColor: AppColors.disabled,
        disabledForegroundColor: AppColors.muted,
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        textStyle: Theme.of(context).textTheme.titleMedium,
        side: secondary && enabled
            ? const BorderSide(color: AppColors.primary, width: 2)
            : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 22), const SizedBox(width: 8)],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
