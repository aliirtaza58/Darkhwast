import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../cities.dart';
import '../data/database.dart';
import '../l10n/app_localizations.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../services/auth_service.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../validators.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/labelled_field.dart';
import '../widgets/speaker_button.dart';

// 04 Profile Setup
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameRoman = TextEditingController();
  final _nameUr = TextEditingController();
  final _cnic = TextEditingController();
  final _mobile = TextEditingController();
  String _city = cities.keys.first;
  bool _checked = false;
  final _nameKey = GlobalKey();
  final _urKey = GlobalKey();
  final _cnicKey = GlobalKey();
  final _mobileKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _mobile.text = ref.read(authProvider).phone;
    _load();
  }

  Future<void> _load() async {
    final profile = await ref.read(databaseProvider).profile();
    if (profile == null || !mounted) return;
    setState(() {
      _nameRoman.text = profile.nameRoman;
      _nameUr.text = profile.nameUr;
      _cnic.text = profile.cnic;
      _mobile.text = profile.phone;
      _city = profile.city;
    });
  }

  @override
  void dispose() {
    _nameRoman.dispose();
    _nameUr.dispose();
    _cnic.dispose();
    _mobile.dispose();
    super.dispose();
  }

  bool get _noName =>
      _nameRoman.text.trim().isEmpty && _nameUr.text.trim().isEmpty;

  bool get _nameNotUrdu =>
      _nameUr.text.trim().isNotEmpty && !hasUrduLetters(_nameUr.text);

  Future<void> _save() async {
    setState(() => _checked = true);
    final mobile = formatMobile(_mobile.text);
    final wrong = _noName
        ? _nameKey
        : _nameNotUrdu
        ? _urKey
        : !isValidCnic(_cnic.text)
        ? _cnicKey
        : mobile == null
        ? _mobileKey
        : null;
    if (wrong != null || mobile == null) {
      // the first mistake may be above the screen, so scroll to it
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final field = wrong?.currentContext;
        if (field != null) {
          Scrollable.ensureVisible(
            field,
            duration: const Duration(milliseconds: 300),
          );
        }
      });
      return;
    }
    // kept before the wait, because the page may close while saving
    final container = ProviderScope.containerOf(context, listen: false);
    await ref
        .read(databaseProvider)
        .saveProfile(
          Profile(
            id: 1,
            nameUr: _nameUr.text.trim(),
            nameRoman: _nameRoman.text.trim(),
            cnic: _cnic.text,
            phone: mobile,
            city: _city,
          ),
        );
    container.invalidate(profileProvider);
    if (!mounted) return;
    // the check report opens this page to fix a detail, so go back there
    context.canPop() ? context.pop() : context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final isUrdu = ref.watch(languageProvider) == urdu;
    return AppPage(
      title: l10n.profileTitle,
      trailing: SpeakerButton(
        text: l10n.profileTitle,
        onPressed: () =>
            readAloud(ref, (t) => '${t.profileTitle}۔ ${t.profileIntro}'),
      ),
      bottom: DarkhwastButton(label: l10n.save, onPressed: _save),
      children: [
        Text(
          l10n.profileIntro,
          style: text.bodyLarge!.copyWith(color: AppColors.muted),
        ),
        LabelledField(
          key: _nameKey,
          label: l10n.nameRoman,
          controller: _nameRoman,
          textDirection: TextDirection.ltr,
          autofillHints: const [AutofillHints.name],
          error: _checked && _noName ? l10n.nameMissing : null,
        ),
        LabelledField(
          key: _urKey,
          label: l10n.nameUrdu,
          controller: _nameUr,
          textDirection: TextDirection.rtl,
          helper: l10n.nameHelp,
          error: _checked && _nameNotUrdu ? l10n.nameNotUrdu : null,
        ),
        LabelledField(
          key: _cnicKey,
          label: l10n.cnic,
          controller: _cnic,
          number: true,
          formatters: [CnicFormatter()],
          helper: l10n.cnicHelp,
          error: _checked && !isValidCnic(_cnic.text)
              ? ltrNumbers(l10n.cnicWrong)
              : null,
        ),
        LabelledField(
          key: _mobileKey,
          label: l10n.mobile,
          controller: _mobile,
          number: true,
          error: _checked && formatMobile(_mobile.text) == null
              ? ltrNumbers(l10n.mobileWrong)
              : null,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s1,
          children: [
            Text(l10n.city, style: text.labelLarge),
            DropdownButtonFormField(
              // a new key shows the saved city once it has loaded
              key: ValueKey(_city),
              initialValue: _city,
              isExpanded: true,
              itemHeight: null,
              style: text.bodyLarge,
              items: [
                for (final entry in cities.entries)
                  DropdownMenuItem(
                    value: entry.key,
                    child: Text(isUrdu ? entry.value.$1 : entry.value.$2),
                  ),
              ],
              onChanged: (city) => setState(() => _city = city!),
            ),
          ],
        ),
      ],
    );
  }
}
