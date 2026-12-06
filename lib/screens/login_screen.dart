import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../ltr_numbers.dart';
import '../services/auth_service.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../validators.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/labelled_field.dart';
import '../widgets/speaker_button.dart';

String loginErrorText(AppLocalizations l10n, LoginError error) {
  return switch (error) {
    LoginError.wrongCode => l10n.wrongCode,
    LoginError.codeExpired => l10n.codeExpired,
    LoginError.noInternet => l10n.noInternet,
    LoginError.tooManyTries => l10n.tooManyTries,
    LoginError.smsUnavailable => l10n.smsUnavailable,
    LoginError.other => l10n.loginFailed,
  };
}

// 02 Phone Login
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _mobile = TextEditingController();
  bool _sending = false;
  bool _wrongNumber = false;
  LoginError? _error;

  @override
  void dispose() {
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final mobile = formatMobile(_mobile.text);
    setState(() {
      _wrongNumber = mobile == null;
      _error = null;
      _sending = mobile != null;
    });
    if (mobile == null) return;
    try {
      await ref.read(authProvider).sendCode(mobile);
      if (mounted) context.push('/login/otp');
    } on LoginError catch (error) {
      if (mounted) setState(() => _error = error);
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final error = _error;
    return AppPage(
      title: l10n.loginTitle,
      trailing: SpeakerButton(
        text: l10n.enterMobile,
        onPressed: () =>
            readAloud(ref, (t) => '${t.enterMobile}۔ ${t.codeWillCome}'),
      ),
      bottom: DarkhwastButton(
        label: l10n.sendCode,
        onPressed: _sending ? null : _send,
      ),
      children: [
        Text(l10n.enterMobile, style: text.headlineMedium),
        Text(
          l10n.codeWillCome,
          style: text.bodyLarge!.copyWith(color: AppColors.muted),
        ),
        LabelledField(
          label: l10n.mobile,
          controller: _mobile,
          hint: '300 1234567',
          helper: l10n.mobileHelp,
          error: _wrongNumber
              ? ltrNumbers(l10n.mobileWrong)
              : error == null
              ? null
              : loginErrorText(l10n, error),
          number: true,
          autofillHints: const [AutofillHints.telephoneNumber],
          prefix: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              widthFactor: 1,
              child: Text(
                '+92',
                style: text.titleMedium!.copyWith(
                  fontFamily: inter,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          child: Row(
            spacing: 10,
            children: [
              const Icon(LucideIcons.lock, size: 20, color: AppColors.primary),
              Expanded(child: Text(l10n.mobileUse, style: text.bodySmall)),
            ],
          ),
        ),
      ],
    );
  }
}
