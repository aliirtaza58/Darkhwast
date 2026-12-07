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

// The usual boxes on a LESCO complaint form, shown when a photo cannot be read.
// TODO-VERIFY: check against a real LESCO form before release.
const formFields = [
  {
    'kind': 'name',
    'printed': "Name of Applicant",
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
    'kind': 'father',
    'printed': "Father's / Husband's Name",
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
    'kind': 'cnic',
    'printed': "CNIC No.",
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
    'kind': 'reference',
    'printed': "Reference No.",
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
    'kind': 'mobile',
    'printed': "Mobile No.",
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
    'kind': 'address',
    'printed': "Address",
    'label': {'ur': 'پتہ', 'roman': 'Pata', 'en': 'Address'},
    'help': {
      'ur': 'وہ پتہ جہاں بجلی کا میٹر لگا ہے۔',
      'roman': 'Woh pata jahan bijli ka meter laga hai.',
      'en': 'The address where the electricity meter is.',
    },
    'example': 'Makan 12, Gali 3, Lahore',
  },
  {
    'kind': 'date',
    'printed': "Date",
    'label': {'ur': 'تاریخ', 'roman': 'Tareekh', 'en': 'Date'},
    'help': {
      'ur': 'جس دن آپ فارم جمع کر رہے ہیں، اس دن کی تاریخ۔',
      'roman': 'Jis din aap form jama kar rahe hain, us din ki tareekh.',
      'en': 'The date of the day you hand in the form.',
    },
    'example': '08-12-2026',
  },
  {
    'kind': 'signature',
    'printed': "Signature / Thumb",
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

const _numberKinds = {'cnic', 'mobile', 'reference', 'number'};

enum _Step { start, reading, failed, boxes, summary }

// 15 Scan Form and Explain. Gemini reads the photo of any form, and the app
// shows each box the form asks for, explains it and helps fill it in.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  _Step _step = _Step.start;
  ScanError? _error;
  Map<String, dynamic>? _form;
  List<Map<String, dynamic>> _fields = [];
  List<TextEditingController> _answers = [];
  final _fromProfile = <int>{};
  int _at = 0;
  bool _listening = false;

  @override
  void dispose() {
    for (final controller in _answers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _scan() async {
    setState(() => _step = _Step.reading);
    Map<String, dynamic>? form;
    try {
      form = await ref.read(scannerProvider).scan();
    } on ScanError catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _step = _Step.failed;
      });
      return;
    } catch (_) {
      // the error may hold form text, so it is not logged
      if (!mounted) return;
      setState(() {
        _error = ScanError.failed;
        _step = _Step.failed;
      });
      return;
    }
    if (!mounted) return;
    if (form == null) {
      setState(() => _step = _Step.start);
      return;
    }
    await _showBoxes(form, [
      for (final field in form['fields'] as List) field as Map<String, dynamic>,
    ]);
  }

  Future<void> _showBoxes(
    Map<String, dynamic>? form,
    List<Map<String, dynamic>> fields,
  ) async {
    final profile = await ref.read(profileProvider.future);
    if (!mounted) return;
    final known = {
      'name': profile?.nameRoman,
      'cnic': profile?.cnic,
      'mobile': profile?.phone,
    };
    for (final controller in _answers) {
      controller.dispose();
    }
    _fromProfile.clear();
    final answers = <TextEditingController>[];
    for (var i = 0; i < fields.length; i++) {
      // rebuild so a wrong CNIC or number shows its message while typing
      final controller = TextEditingController()
        ..addListener(() => setState(() {}));
      final value = known[fields[i]['kind']];
      if (value != null && value.isNotEmpty) {
        controller.text = value;
        _fromProfile.add(i);
      }
      answers.add(controller);
    }
    setState(() {
      _form = form;
      _fields = fields;
      _answers = answers;
      _at = 0;
      _step = _Step.boxes;
    });
  }

  Future<void> _speak(int index) async {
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
              _answers[index].text = _spokenValue(
                _fields[index]['kind'],
                words,
              );
              _fromProfile.remove(index);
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

  String _spokenValue(String kind, String words) {
    if (!_numberKinds.contains(kind)) return words;
    final digits = spokenDigits(words) ?? words;
    if (kind != 'cnic') return digits;
    return CnicFormatter()
        .formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(text: digits),
        )
        .text;
  }

  String? _problem(int index, AppLocalizations l10n) {
    final kind = _fields[index]['kind'];
    final value = _answers[index].text.trim();
    if (value.isEmpty) return null;
    if (kind == 'cnic' && !isValidCnic(value)) return l10n.cnicWrong;
    if (kind == 'mobile' && formatMobile(value) == null) {
      return l10n.mobileWrong;
    }
    // only the LESCO guide knows the reference number is 14 digits
    if (kind == 'reference' && _form == null && !isValidLescoRef(value)) {
      return l10n.exampleRef;
    }
    return null;
  }

  void _notThis() {
    setState(() {
      _fields = [..._fields]..removeAt(_at);
      _answers = [..._answers]..removeAt(_at).dispose();
      final moved = {
        for (final i in _fromProfile)
          if (i != _at) i > _at ? i - 1 : i,
      };
      _fromProfile
        ..clear()
        ..addAll(moved);
      if (_at >= _fields.length) _at = _fields.length - 1;
    });
  }

  String _errorText(AppLocalizations l10n) {
    return switch (_error) {
      ScanError.noInternet => l10n.scanNoInternet,
      ScanError.busy => l10n.scanBusy,
      ScanError.notAForm => l10n.scanFailed,
      _ => l10n.scanError,
    };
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
      onPressed: () => _showBoxes(null, formFields),
    );
    switch (_step) {
      case _Step.start:
      case _Step.failed:
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            DarkhwastButton(
              label: _step == _Step.start ? l10n.scanStart : l10n.scanAgain,
              icon: LucideIcons.camera,
              onPressed: _scan,
            ),
            template,
          ],
        );
      case _Step.reading:
        return null;
      case _Step.boxes:
        final last = _at == _fields.length - 1;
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
          Expanded(child: Text(_errorText(l10n), style: text.titleMedium)),
        ],
      ),
      if (_error == ScanError.notAForm || _error == ScanError.failed)
        Text(l10n.scanFailedTips, style: text.bodyLarge),
    ];
  }

  // The label as printed on the paper, so the user can find the box.
  Widget _printed(String printed, TextStyle style) {
    final urduText = hasUrduLetters(printed);
    return Text(
      printed,
      textDirection: urduText ? TextDirection.rtl : TextDirection.ltr,
      style: urduText
          ? style.copyWith(fontFamily: nastaliq, height: 1.9)
          : style,
    );
  }

  List<Widget> _boxesView(AppLocalizations l10n) {
    final language = ref.watch(languageProvider);
    final text = Theme.of(context).textTheme;
    final field = _fields[_at];
    final label = field['label'] as Map<String, dynamic>;
    final help = field['help'] as Map<String, dynamic>;
    final example = field['example'] as String;
    final kind = field['kind'] as String;
    final form = _form;

    return [
      if (form != null) ...[
        Text(pick(form['title'], language), style: text.titleMedium),
        Text(pick(form['purpose'], language), style: text.bodyLarge),
      ],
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
            for (var i = 0; i < _fields.length; i++)
              Semantics(
                button: true,
                selected: i == _at,
                label: pick(_fields[i]['label'], language),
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
                    child: _printed(
                      _fields[i]['printed'] as String,
                      text.bodySmall!.copyWith(color: AppColors.muted),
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
            if (form != null)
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
            Text(
              '${l10n.scanOnForm}:',
              style: text.bodySmall!.copyWith(color: AppColors.muted),
            ),
            _printed(field['printed'] as String, text.labelLarge!),
            Text(ltrNumbers(pick(help, language)), style: text.bodyLarge),
            if (example.isNotEmpty)
              Text(
                ltrNumbers('${l10n.exampleLabel}: $example'),
                style: text.labelLarge!.copyWith(color: AppColors.primary),
              ),
          ],
        ),
      ),
      if (kind == 'signature')
        Text(l10n.scanSign, style: text.bodyLarge)
      else ...[
        LabelledField(
          key: ObjectKey(_answers[_at]),
          label: l10n.scanAnswer,
          controller: _answers[_at],
          number: _numberKinds.contains(kind),
          formatters: kind == 'cnic' ? [CnicFormatter()] : null,
          helper: _fromProfile.contains(_at) ? l10n.scanFromProfile : null,
          error: _problem(_at, l10n),
        ),
        DarkhwastButton.secondary(
          label: l10n.scanSpeak,
          icon: LucideIcons.mic,
          onPressed: _listening ? null : () => _speak(_at),
        ),
      ],
      if (_fields.length > 1)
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
      for (var i = 0; i < _fields.length; i++)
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
                      pick(_fields[i]['label'], language),
                      style: text.bodySmall!.copyWith(color: AppColors.muted),
                    ),
                    _printed(
                      _fields[i]['printed'] as String,
                      text.bodySmall!.copyWith(color: AppColors.muted),
                    ),
                    Text(
                      _fields[i]['kind'] == 'signature'
                          ? l10n.scanSign
                          : _answers[i].text.trim().isEmpty
                          ? l10n.emptyAnswer
                          : ltrNumbers(_answers[i].text.trim()),
                      style: text.labelLarge,
                    ),
                  ],
                ),
              ),
              if (_fields[i]['kind'] != 'signature' &&
                  _answers[i].text.trim().isNotEmpty)
                IconButton(
                  tooltip: l10n.scanCopy,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(LucideIcons.copy, color: AppColors.primary),
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: _answers[i].text.trim()),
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
