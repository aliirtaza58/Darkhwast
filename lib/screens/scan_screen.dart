import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../data/database.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../number_parser.dart';
import '../services/scanner.dart';
import '../services/speaker.dart';
import '../services/voice.dart';
import '../theme.dart';
import '../validators.dart';
import '../widgets/app_page.dart';
import '../widgets/darkhwast_button.dart';
import '../widgets/labelled_field.dart';
import '../widgets/speaker_button.dart';
import '../widgets/tag.dart';
import '../workflow.dart';

// The usual boxes on a LESCO complaint form, in the order they are printed.
// TODO-VERIFY: check against a real LESCO form before release.
const formFields = [
  {
    'id': 'name',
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
    'id': 'father',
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
    'id': 'cnic',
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
    'id': 'reference',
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
    'id': 'mobile',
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
    'id': 'address',
    'label': {'ur': 'پتہ', 'roman': 'Pata', 'en': 'Address'},
    'help': {
      'ur': 'وہ پتہ جہاں بجلی کا میٹر لگا ہے۔',
      'roman': 'Woh pata jahan bijli ka meter laga hai.',
      'en': 'The address where the electricity meter is.',
    },
    'example': 'Makan 12, Gali 3, Lahore',
  },
  {
    'id': 'date',
    'label': {'ur': 'تاریخ', 'roman': 'Tareekh', 'en': 'Date'},
    'help': {
      'ur': 'جس دن آپ فارم جمع کر رہے ہیں، اس دن کی تاریخ۔',
      'roman': 'Jis din aap form jama kar rahe hain, us din ki tareekh.',
      'en': 'The date of the day you hand in the form.',
    },
    'example': '08-12-2026',
  },
  {
    'id': 'signature',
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

Map<String, dynamic> fieldById(String id) =>
    formFields.firstWhere((field) => field['id'] == id);

const _numberFields = {'cnic', 'reference', 'mobile'};

enum _Step { start, reading, failed, boxes, summary }

// 15 Scan Form and Explain. Reads the printed English words on a form photo,
// finds the boxes it knows, explains each one and helps fill it in.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  _Step _step = _Step.start;
  List<String> _boxes = [];
  bool _fromPhoto = false;
  int _at = 0;
  bool _listening = false;
  final _answers = <String, TextEditingController>{};
  final _fromProfile = <String>{};

  @override
  void dispose() {
    for (final controller in _answers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _scan() async {
    setState(() => _step = _Step.reading);
    List<String>? lines;
    try {
      lines = await ref.read(scannerProvider).scan();
    } catch (_) {
      // the error may hold form text, so it is not logged
      lines = [];
    }
    if (!mounted) return;
    if (lines == null) {
      setState(() => _step = _Step.start);
      return;
    }
    final found = matchFields(lines);
    if (found.isEmpty) {
      setState(() => _step = _Step.failed);
      return;
    }
    await _showBoxes(found, fromPhoto: true);
  }

  Future<void> _showBoxes(List<String> ids, {required bool fromPhoto}) async {
    final profile = await ref.read(profileProvider.future);
    if (!mounted) return;
    final known = {
      'name': profile?.nameRoman,
      'cnic': profile?.cnic,
      'mobile': profile?.phone,
    };
    for (final id in ids) {
      final controller = _answers.putIfAbsent(
        id,
        // rebuild so a wrong CNIC or number shows its message while typing
        () => TextEditingController()..addListener(() => setState(() {})),
      );
      final value = known[id];
      if (controller.text.isEmpty && value != null && value.isNotEmpty) {
        controller.text = value;
        _fromProfile.add(id);
      }
    }
    setState(() {
      _boxes = ids;
      _fromPhoto = fromPhoto;
      _at = 0;
      _step = _Step.boxes;
    });
  }

  Future<void> _speak(String id) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _listening = true);
    await ref
        .read(voiceProvider)
        .listen(
          english: ref.read(languageProvider) == english,
          onWords: (words, done) {
            if (!mounted) return;
            setState(() {
              _answers[id]!.text = _spokenValue(id, words);
              _fromProfile.remove(id);
              if (done) _listening = false;
            });
          },
          onError: (_) {
            if (!mounted) return;
            setState(() => _listening = false);
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.scanVoiceError)),
            );
          },
        );
  }

  String _spokenValue(String id, String words) {
    if (!_numberFields.contains(id)) return words;
    final digits = spokenDigits(words) ?? words;
    if (id != 'cnic') return digits;
    return CnicFormatter()
        .formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(text: digits),
        )
        .text;
  }

  String? _problem(String id, AppLocalizations l10n) {
    final value = _answers[id]!.text.trim();
    if (value.isEmpty) return null;
    if (id == 'cnic' && !isValidCnic(value)) return l10n.cnicWrong;
    if (id == 'mobile' && formatMobile(value) == null) return l10n.mobileWrong;
    if (id == 'reference' && !isValidLescoRef(value)) return l10n.exampleRef;
    return null;
  }

  void _notThis() {
    setState(() {
      _boxes = [..._boxes]..removeAt(_at);
      if (_at >= _boxes.length) _at = _boxes.length - 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppPage(
      title: l10n.scanTitle,
      trailing: SpeakerButton(
        text: l10n.scanTitle,
        onPressed: () => readAloud(
          ref,
          (t) => _step == _Step.start
              ? '${t.scanTitle}۔ ${t.scanStartHint}'
              : '${t.scanTitle}۔ ${t.scanNote}',
        ),
      ),
      bottom: _bottom(l10n),
      children: switch (_step) {
        _Step.start => _startView(l10n),
        _Step.reading => _readingView(l10n),
        _Step.failed => _failedView(l10n),
        _Step.boxes => _boxesView(l10n),
        _Step.summary => _summaryView(l10n),
      },
    );
  }

  Widget? _bottom(AppLocalizations l10n) {
    final template = DarkhwastButton.secondary(
      label: l10n.scanTemplate,
      onPressed: () => _showBoxes([
        for (final field in formFields) field['id'] as String,
      ], fromPhoto: false),
    );
    switch (_step) {
      case _Step.start:
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            DarkhwastButton(
              label: l10n.scanStart,
              icon: LucideIcons.camera,
              onPressed: _scan,
            ),
            template,
          ],
        );
      case _Step.reading:
        return null;
      case _Step.failed:
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            DarkhwastButton(
              label: l10n.scanAgain,
              icon: LucideIcons.camera,
              onPressed: _scan,
            ),
            template,
          ],
        );
      case _Step.boxes:
        final last = _at == _boxes.length - 1;
        return Row(
          spacing: 12,
          children: [
            Expanded(
              child: DarkhwastButton.secondary(
                label: l10n.prevField,
                onPressed: _at == 0 ? null : () => setState(() => _at--),
              ),
            ),
            Expanded(
              child: DarkhwastButton(
                label: last ? l10n.scanDone : l10n.nextField,
                onPressed: () => setState(() {
                  if (last) {
                    _step = _Step.summary;
                  } else {
                    _at++;
                  }
                }),
              ),
            ),
          ],
        );
      case _Step.summary:
        return DarkhwastButton.secondary(
          label: l10n.scanBack,
          onPressed: () => setState(() => _step = _Step.boxes),
        );
    }
  }

  List<Widget> _startView(AppLocalizations l10n) {
    final text = Theme.of(context).textTheme;
    return [
      const Icon(LucideIcons.scanText, size: 64, color: AppColors.primary),
      Text(l10n.scanStartHint, style: text.bodyLarge),
      Row(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.lock, size: 18, color: AppColors.muted),
          Expanded(
            child: Text(
              l10n.scanPrivacy,
              style: text.bodySmall!.copyWith(color: AppColors.muted),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _readingView(AppLocalizations l10n) {
    return [
      const SizedBox(height: 48),
      const Center(child: CircularProgressIndicator()),
      Text(
        l10n.scanReading,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    ];
  }

  List<Widget> _failedView(AppLocalizations l10n) {
    final text = Theme.of(context).textTheme;
    return [
      Row(
        spacing: 8,
        children: [
          const Icon(
            LucideIcons.circleAlert,
            size: 24,
            color: AppColors.attention,
          ),
          Expanded(child: Text(l10n.scanFailed, style: text.titleMedium)),
        ],
      ),
      Text(l10n.scanFailedTips, style: text.bodyLarge),
    ];
  }

  List<Widget> _boxesView(AppLocalizations l10n) {
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final id = _boxes[_at];
    final field = fieldById(id);
    final label = field['label'] as Map<String, dynamic>;
    final help = field['help'] as Map<String, dynamic>;
    final example = field['example'] as String;

    return [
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
            for (var i = 0; i < _boxes.length; i++)
              Semantics(
                button: true,
                selected: i == _at,
                label: pick(
                  fieldById(_boxes[i])['label'] as Map<String, dynamic>,
                  language,
                ),
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => setState(() => _at = i),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: AlignmentDirectional.centerStart,
                    decoration: BoxDecoration(
                      color: i == _at ? AppColors.primaryTint : null,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: i == _at ? AppColors.primary : AppColors.border,
                        width: i == _at ? 2.5 : 1,
                      ),
                    ),
                    child: Text(
                      pick(
                        fieldById(_boxes[i])['label'] as Map<String, dynamic>,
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
            if (_fromPhoto)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Tag(l10n.scanFromPhoto, color: AppColors.attention),
              ),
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
      if (id == 'signature')
        Text(l10n.scanSign, style: text.bodyLarge)
      else ...[
        LabelledField(
          key: ValueKey(id),
          label: l10n.scanAnswer,
          controller: _answers[id]!,
          number: _numberFields.contains(id),
          formatters: id == 'cnic' ? [CnicFormatter()] : null,
          helper: _fromProfile.contains(id) ? l10n.scanFromProfile : null,
          error: _problem(id, l10n),
        ),
        DarkhwastButton.secondary(
          label: l10n.scanSpeak,
          icon: LucideIcons.mic,
          onPressed: _listening ? null : () => _speak(id),
        ),
      ],
      if (_fromPhoto && _boxes.length > 1)
        TextButton(onPressed: _notThis, child: Text(l10n.scanNotThis)),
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
    ];
  }

  List<Widget> _summaryView(AppLocalizations l10n) {
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final messenger = ScaffoldMessenger.of(context);
    return [
      Text(l10n.scanSummary, style: text.titleMedium),
      Text(l10n.scanSummaryHint, style: text.bodyLarge),
      for (final id in _boxes)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pick(
                        fieldById(id)['label'] as Map<String, dynamic>,
                        language,
                      ),
                      style: text.bodySmall!.copyWith(color: AppColors.muted),
                    ),
                    Text(
                      id == 'signature'
                          ? l10n.scanSign
                          : _answers[id]!.text.trim().isEmpty
                          ? l10n.emptyAnswer
                          : ltrNumbers(_answers[id]!.text.trim()),
                      style: text.labelLarge,
                    ),
                  ],
                ),
              ),
              if (id != 'signature' && _answers[id]!.text.trim().isNotEmpty)
                IconButton(
                  tooltip: l10n.scanCopy,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(LucideIcons.copy, color: AppColors.primary),
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: _answers[id]!.text.trim()),
                    );
                    messenger.showSnackBar(
                      SnackBar(content: Text(l10n.scanCopied)),
                    );
                  },
                ),
            ],
          ),
        ),
    ];
  }
}
