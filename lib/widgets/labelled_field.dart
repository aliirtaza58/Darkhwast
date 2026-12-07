import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class LabelledField extends StatelessWidget {
  const LabelledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.error,
    this.prefix,
    this.number = false,
    this.textDirection,
    this.formatters,
    this.autofillHints,
    this.onTap,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? error;
  final Widget? prefix;
  final bool number;
  final TextDirection? textDirection;
  final List<TextInputFormatter>? formatters;
  final List<String>? autofillHints;
  // set for boxes filled by a picker, such as a date, instead of typing
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final error = this.error;
    final helper = this.helper;
    final field = TextField(
      controller: controller,
      keyboardType: number ? TextInputType.phone : TextInputType.name,
      textDirection: textDirection,
      style: number ? text.bodyLarge!.copyWith(fontFamily: inter) : null,
      inputFormatters: formatters,
      autofillHints: autofillHints,
      readOnly: onTap != null,
      onTap: onTap,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: number ? const TextStyle(fontFamily: inter) : null,
        prefixIcon: prefix,
        enabledBorder: error == null
            ? null
            : Theme.of(context).inputDecorationTheme.errorBorder,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s1,
      children: [
        ExcludeSemantics(child: Text(label, style: text.labelLarge)),
        Semantics(
          label: label,
          // numbers read left to right in every language
          child: number
              ? Directionality(textDirection: TextDirection.ltr, child: field)
              : field,
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: text.bodySmall!.copyWith(color: AppColors.attention),
            ),
          )
        else if (helper != null)
          Text(helper, style: text.bodySmall!.copyWith(color: AppColors.muted)),
      ],
    );
  }
}
