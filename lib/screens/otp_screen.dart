import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../l10n/app_localizations.dart';
import '../ltr_numbers.dart';
import '../services/auth_service.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../validators.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import 'login_screen.dart';

// 03 OTP Verify
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _code = TextEditingController();
  late final StreamSubscription<bool> _signedIn;
  late Timer _timer;
  int _secondsLeft = 60;
  bool _busy = false;
  LoginError? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _signedIn = ref.read(authProvider).signedInChanges.listen((signedIn) async {
      if (!signedIn) return;
      final profile = await ref.read(databaseProvider).profile();
      if (mounted) context.go(profile == null ? '/profile/setup' : '/home');
    });
  }

  @override
  void dispose() {
    _signedIn.cancel();
    _timer.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startTimer() {
    _secondsLeft = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft--);
      if (_secondsLeft == 0) timer.cancel();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on LoginError catch (error) {
      if (mounted) setState(() => _error = error);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _resend() {
    return _run(() async {
      final auth = ref.read(authProvider);
      await auth.sendCode(auth.phone);
      if (mounted) setState(_startTimer);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final error = _error;
    final code = digitsOnly(_code.text);
    final seconds = '${_secondsLeft % 60}'.padLeft(2, '0');
    final time = '${_secondsLeft ~/ 60}:$seconds';
    final link = TextButton.styleFrom(
      foregroundColor: AppColors.primary,
      minimumSize: const Size(44, 44),
      textStyle: text.labelLarge,
    );
    // going back while a check runs would lose the sign-in when it finishes
    return PopScope(
      canPop: !_busy,
      child: AppPage(
        title: l10n.otpTitle,
        trailing: SpeakerButton(
          text: l10n.enterCode,
          onPressed: () => readAloud(ref, (t) => t.enterCode),
        ),
        bottom: DarkhwastButton(
          label: l10n.verify,
          onPressed: code.length == 6 && !_busy
              ? () => _run(() => ref.read(authProvider).verify(code))
              : null,
        ),
        children: [
          Text(l10n.enterCode, style: text.headlineMedium),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                ltrNumbers(l10n.sentTo(ref.read(authProvider).phone)),
                style: text.bodyLarge!.copyWith(color: AppColors.muted),
              ),
              TextButton(
                onPressed: _busy ? null : () => context.pop(),
                style: link,
                child: Text(l10n.change),
              ),
            ],
          ),
          _codeBoxes(l10n, code),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                loginErrorText(l10n, error),
                style: text.bodyLarge!.copyWith(color: AppColors.attention),
              ),
            ),
          Row(
            spacing: 8,
            children: [
              const Icon(LucideIcons.info, size: 18, color: AppColors.muted),
              Expanded(
                child: Text(
                  l10n.codeAutoFill,
                  style: text.bodySmall!.copyWith(color: AppColors.muted),
                ),
              ),
            ],
          ),
          Center(
            child: TextButton(
              onPressed: _secondsLeft == 0 && !_busy ? _resend : null,
              style: link,
              child: Text(
                _secondsLeft == 0
                    ? l10n.resend
                    : ltrNumbers(l10n.resendIn(time)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // One invisible text field lies over six boxes that show its digits.
  Widget _codeBoxes(AppLocalizations l10n, String code) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: Row(
              spacing: 8,
              children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Container(
                      height: 60,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(AppRadius.button),
                        border: Border.all(
                          color: i == code.length
                              ? AppColors.primary
                              : i < code.length
                              ? AppColors.muted
                              : AppColors.border,
                          width: i == code.length ? 2.5 : 1.5,
                        ),
                      ),
                      child: FittedBox(
                        child: Text(
                          i < code.length ? code[i] : '',
                          style: Theme.of(context).textTheme.headlineMedium!
                              .copyWith(fontFamily: inter, height: 1.3),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: Semantics(
                label: l10n.enterCode,
                child: TextField(
                  controller: _code,
                  autofocus: true,
                  maxLength: 6,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9۰-۹٠-٩]')),
                  ],
                  autofillHints: const [AutofillHints.oneTimeCode],
                  enableInteractiveSelection: false,
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
