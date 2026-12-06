import 'package:material_ui/material_ui.dart';

import '../theme.dart';

// Small rounded label: green for good news, orange for attention, grey otherwise.
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final background = color == AppColors.primary
        ? AppColors.primaryTint
        : color == AppColors.attention
        ? AppColors.attentionTint
        : AppColors.surface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: color == AppColors.muted
            ? Border.all(color: AppColors.border)
            : null,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge!.copyWith(color: color),
      ),
    );
  }
}
