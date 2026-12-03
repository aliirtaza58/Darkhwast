import 'package:material_ui/material_ui.dart';

// Values copied from the Figma "Darkhwast Tokens" collection.
class AppColors {
  static const primary = Color(0xFF0B6E4F);
  static const primaryTint = Color(0xFFE3F1EB);
  static const ink = Color(0xFF1B1F23);
  static const muted = Color(0xFF5B6168);
  static const surface = Color(0xFFF7F5F0);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFD9D5CC);
  static const attention = Color(0xFFB54708);
  static const attentionTint = Color(0xFFFDF0E6);
  static const disabled = Color(0xFFC9CDD2);
}

class AppSpace {
  static const s1 = 8.0;
  static const s2 = 16.0;
  static const s3 = 24.0;
  static const s4 = 32.0;
}

class AppRadius {
  static const card = 12.0;
  static const button = 10.0;
}

const inter = 'Inter';
const nastaliq = 'NotoNastaliqUrdu';

// Nastaliq is much taller than Latin text, so it needs double line height.
ThemeData buildTheme({required bool urduScript}) {
  TextStyle style(double size, double lineHeight, FontWeight weight) {
    return TextStyle(
      fontFamily: urduScript ? nastaliq : inter,
      fontFamilyFallback: [urduScript ? inter : nastaliq],
      fontSize: size,
      height: urduScript ? 2 : lineHeight / size,
      fontWeight: weight,
      color: AppColors.ink,
      letterSpacing: 0,
    );
  }

  final text = TextTheme(
    headlineMedium: style(24, 32, FontWeight.w700),
    titleLarge: style(20, 28, FontWeight.w600),
    titleMedium: style(16, 24, FontWeight.w600),
    bodyLarge: style(16, 24, FontWeight.w400),
    bodyMedium: style(16, 24, FontWeight.w400),
    labelLarge: style(14, 20, FontWeight.w500),
    bodySmall: style(13, 18, FontWeight.w400),
  );

  OutlineInputBorder inputBorder(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return ThemeData(
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      secondary: AppColors.primary,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.attention,
      outline: AppColors.border,
    ),
    scaffoldBackgroundColor: AppColors.surface,
    textTheme: text,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      hintStyle: text.bodyLarge!.copyWith(color: AppColors.muted),
      contentPadding: const EdgeInsets.all(AppSpace.s2),
      constraints: const BoxConstraints(minHeight: 56),
      enabledBorder: inputBorder(AppColors.muted, 1.5),
      focusedBorder: inputBorder(AppColors.primary, 2.5),
      errorBorder: inputBorder(AppColors.attention, 1.5),
      focusedErrorBorder: inputBorder(AppColors.attention, 2.5),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.primaryTint,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => text.labelLarge!.copyWith(
          color: states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.muted,
        ),
      ),
    ),
  );
}
