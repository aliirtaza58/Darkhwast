import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../services/speaker.dart';
import '../theme.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/speaker_button.dart';
import '../workflow.dart';

// The usual boxes on a LESCO complaint form.
// TODO-VERIFY: check against a real LESCO form before release.
const formFields = [
  {
    'label': {
      'ur': 'درخواست گزار کا نام',
      'roman': 'Darkhwast guzar ka naam',
      'en': 'Applicant name',
    },
    'help': {
      'ur': 'اپنا پورا نام لکھیں، جیسا شناختی کارڈ پر ہے۔',
      'roman': 'Apna poora naam likhein, jaisa shanakhti card par hai.',
      'en': 'Write your full name as it is on your CNIC.',
    },
    'example': 'Imran Ahmed',
  },
  {
    'label': {
      'ur': 'والد یا شوہر کا نام',
      'roman': 'Walid ya shohar ka naam',
      'en': "Father's or husband's name",
    },
    'help': {
      'ur': 'شناختی کارڈ پر لکھا والد یا شوہر کا نام۔',
      'roman': 'Shanakhti card par likha walid ya shohar ka naam.',
      'en': "The father's or husband's name on your CNIC.",
    },
    'example': 'Ahmed Ali',
  },
  {
    'label': {
      'ur': 'درخواست گزار کا شناختی کارڈ نمبر',
      'roman': 'Darkhwast guzar ka CNIC number',
      'en': "Applicant's CNIC number",
    },
    'help': {
      'ur': 'یہاں اپنا 13 ہندسوں کا شناختی کارڈ نمبر لکھیں۔',
      'roman': 'Yahan apna 13 hindsay ka CNIC number likhein, jo aap ke shanakhti card par hota hai.',
      'en': 'Write your 13-digit CNIC number from your identity card.',
    },
    'example': '35202-1234567-1',
  },
  {
    'label': {
      'ur': 'ریفرنس نمبر',
      'roman': 'Reference number',
      'en': 'Reference number',
    },
    'help': {
      'ur': 'بجلی کے بل کے اوپر لکھا 14 ہندسوں کا نمبر۔',
      'roman': 'Bijli ke bill ke upar likha 14 hindsay ka number.',
      'en': 'The 14-digit number at the top of your electricity bill.',
    },
    'example': '12 11253 1234567',
  },
  {
    'label': {
      'ur': 'موبائل نمبر',
      'roman': 'Mobile number',
      'en': 'Mobile number',
    },
    'help': {
      'ur': 'وہ نمبر جس پر دفتر آپ سے رابطہ کر سکے۔',
      'roman': 'Woh number jis par daftar aap se rabta kar sake.',
      'en': 'A number where the office can reach you.',
    },
    'example': '0300-1234567',
  },
  {
    'label': {'ur': 'پتہ', 'roman': 'Pata', 'en': 'Address'},
    'help': {
      'ur': 'وہ پتہ جہاں بجلی کا میٹر لگا ہے۔',
      'roman': 'Woh pata jahan bijli ka meter laga hai.',
      'en': 'The address where the electricity meter is.',
    },
    'example': 'Makan 12, Gali 3, Lahore',
  },
  {
    'label': {
      'ur': 'دستخط یا انگوٹھا',
      'roman': 'Dastakhat ya angootha',
      'en': 'Signature or thumbprint',
    },
    'help': {
      'ur': 'یہاں اپنے دستخط کریں یا انگوٹھا لگائیں۔',
      'roman': 'Yahan apne dastakhat karein ya angootha lagayein.',
      'en': 'Sign here or put your thumbprint.',
    },
    'example': '',
  },
];

// 15 Scan Form and Explain. Reading Urdu forms from a photo is not possible
// on the phone yet, so it explains the usual boxes of the form instead.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  int _field = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final field = formFields[_field];
    final label = field['label'] as Map<String, dynamic>;
    final help = field['help'] as Map<String, dynamic>;
    final example = field['example'] as String;

    return AppPage(
      title: l10n.scanTitle,
      trailing: SpeakerButton(
        text: l10n.scanTitle,
        onPressed: () => readAloud(ref, (t) => '${t.scanTitle}۔ ${t.scanNote}'),
      ),
      bottom: Row(
        spacing: 12,
        children: [
          Expanded(
            child: DarkhwastButton.secondary(
              label: l10n.prevField,
              onPressed: _field == 0 ? null : () => setState(() => _field--),
            ),
          ),
          Expanded(
            child: DarkhwastButton(
              label: l10n.nextField,
              onPressed: _field == formFields.length - 1
                  ? null
                  : () => setState(() => _field++),
            ),
          ),
        ],
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              for (var i = 0; i < formFields.length; i++)
                Semantics(
                  button: true,
                  selected: i == _field,
                  label: pick(
                    formFields[i]['label'] as Map<String, dynamic>,
                    language,
                  ),
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => setState(() => _field = i),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: AlignmentDirectional.centerStart,
                      decoration: BoxDecoration(
                        color: i == _field ? AppColors.primaryTint : null,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: i == _field
                              ? AppColors.primary
                              : AppColors.border,
                          width: i == _field ? 2.5 : 1,
                        ),
                      ),
                      child: Text(
                        pick(
                          formFields[i]['label'] as Map<String, dynamic>,
                          urdu,
                        ),
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: nastaliq,
                          fontSize: 13,
                          height: 1.9,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            const Icon(LucideIcons.info, size: 18, color: AppColors.muted),
            Expanded(
              child: Text(
                l10n.scanTip,
                style: text.bodySmall!.copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.primaryTint,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.primary, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  SpeakerButton(
                    text: pick(label, language),
                    onPressed: () => readAloudText(ref, help),
                  ),
                  Expanded(
                    child: Text(pick(label, language), style: text.titleMedium),
                  ),
                ],
              ),
              Text(ltrNumbers(pick(help, language)), style: text.bodyLarge),
              if (example.isNotEmpty)
                Text(
                  ltrNumbers('${l10n.exampleLabel}: $example'),
                  style: text.labelLarge!.copyWith(color: AppColors.primary),
                ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              LucideIcons.triangleAlert,
              size: 18,
              color: AppColors.attention,
            ),
            Expanded(child: Text(l10n.scanNote, style: text.bodySmall)),
          ],
        ),
      ],
    );
  }
}
