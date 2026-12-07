import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../data/database.dart';
import '../filled_form.dart';
import '../language.dart';
import '../ltr_numbers.dart';
import '../number_parser.dart';
import '../services/pdf.dart';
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

// The title used for the digital copy of the usual LESCO boxes.
const _templateTitle = {
  'ur': 'بجلی کے بل کی شکایت',
  'roman': 'Bijli ke bill ki shikayat',
  'en': 'Electricity bill complaint',
};

const _numberKinds = {'cnic', 'mobile', 'reference', 'number'};

// What each kind of box lets the user type, so a wrong format cannot go in.
List<TextInputFormatter>? _formatters(String kind) => switch (kind) {
  'cnic' => [CnicFormatter()],
  'mobile' => [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹+\- ]')),
    LengthLimitingTextInputFormatter(15),
  ],
  'reference' => [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹ uUrR-]'))],
  'number' => [FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹]'))],
  _ => null,
};

enum _Step { start, reading, failed, boxes, confirm, form }

// 15 Scan Form and Explain. Gemini reads the photo of any form, the app
// explains each box and helps fill it in, then shows a clean digital copy of
// the form with the answers in place, ready to save as a PDF or share.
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
  bool _busy = false;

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
      'name': form?['direction'] == 'rtl'
          ? profile?.nameUr
          : profile?.nameRoman,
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
      // the LESCO guide boxes have no id, so they get their place in the list
      _fields = [
        for (var i = 0; i < fields.length; i++)
          {...fields[i], 'id': fields[i]['id'] ?? i},
      ];
      _answers = answers;
      _at = 0;
      _step = _Step.boxes;
    });
  }

  Future<void> _speak(int index) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = _answers[index];
    final kind = _fields[index]['kind'] as String;
    setState(() => _listening = true);
    await ref
        .read(voiceProvider)
        .listen(
          english: ref.read(languageProvider) == english,
          onWords: (words, done) {
            if (!mounted) return;
            setState(() {
              if (done) _listening = false;
              // the box may have been removed while the user was speaking
              final at = _answers.indexOf(controller);
              if (at == -1) return;
              controller.text = _spokenValue(kind, words);
              _fromProfile.remove(at);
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

  Future<void> _pickDate(int index) async {
    final controller = _answers[index];
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted || !_answers.contains(controller)) return;
    String two(int n) => n.toString().padLeft(2, '0');
    controller.text = '${two(picked.day)}-${two(picked.month)}-${picked.year}';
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

  // The first box with a wrong CNIC or number, which must be fixed first.
  int? _firstWrong(AppLocalizations l10n) {
    for (var i = 0; i < _fields.length; i++) {
      if (_problem(i, l10n) != null) return i;
    }
    return null;
  }

  // Goes on to the next step, or to the first box that is still wrong.
  void _goTo(_Step step, AppLocalizations l10n) {
    final wrong = _firstWrong(l10n);
    setState(() {
      if (wrong == null) {
        _step = step;
      } else {
        _at = wrong;
        _step = _Step.boxes;
      }
    });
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

  // The form for the digital copy, with only the boxes the user kept.
  Map<String, dynamic> get _filledForm => {
    ...(_form ?? {'title': _templateTitle, 'direction': 'ltr'}),
    'fields': _fields,
  };

  Map<int, String> get _values => {
    for (var i = 0; i < _fields.length; i++)
      _fields[i]['id'] as int: _answers[i].text.trim(),
  };

  Future<void> _pdf(bool share) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final maker = ref.read(pdfProvider);
    setState(() => _busy = true);
    try {
      final bytes = await maker.makeForm(_filledForm, _values);
      if (bytes == null) throw Exception('no pdf');
      share ? await maker.share(bytes) : await maker.save(bytes);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.pdfFailed)));
    }
    if (mounted) setState(() => _busy = false);
  }

  // The phone's back button goes one step back instead of leaving the screen.
  void _stepBack() {
    setState(() {
      switch (_step) {
        case _Step.form:
          _step = _Step.confirm;
        case _Step.confirm:
          _step = _Step.boxes;
        case _Step.boxes when _at > 0:
          _at--;
        default:
          _step = _Step.start;
      }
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
    final inside = {_Step.boxes, _Step.confirm, _Step.form}.contains(_step);
    return PopScope(
      canPop: !inside,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _stepBack();
      },
      child: AppPage(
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
          _Step.confirm => _confirmView(l10n),
          _Step.form => _formView(l10n),
        },
      ),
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
        final wrong = _problem(_at, l10n) != null;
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
                // a wrong CNIC or number must be fixed first, an empty box is fine
                onPressed: wrong
                    ? null
                    : last
                    ? () => _goTo(_Step.confirm, l10n)
                    : () => setState(() => _at++),
              ),
            ),
          ],
        );
      case _Step.confirm:
        return Row(
          spacing: 12,
          children: [
            Expanded(
              child: DarkhwastButton.secondary(
                label: l10n.scanEdit,
                icon: LucideIcons.pencil,
                onPressed: () => setState(() => _step = _Step.boxes),
              ),
            ),
            Expanded(
              child: DarkhwastButton(
                label: l10n.next,
                onPressed: () => _goTo(_Step.form, l10n),
              ),
            ),
          ],
        );
      case _Step.form:
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s1,
          children: [
            DarkhwastButton(
              label: _busy ? l10n.makingPdf : l10n.makePdf,
              icon: LucideIcons.download,
              onPressed: _busy ? null : () => _pdf(false),
            ),
            DarkhwastButton.secondary(
              label: l10n.sharePdf,
              icon: LucideIcons.share2,
              onPressed: _busy ? null : () => _pdf(true),
            ),
          ],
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

  // Printed form text, right to left in the Urdu font when it is Urdu.
  Widget _printed(String printed, TextStyle style, {TextAlign? align}) {
    final urduText = hasUrduLetters(printed);
    return Text(
      ltrNumbers(printed),
      textAlign: align,
      textDirection: urduText ? TextDirection.rtl : TextDirection.ltr,
      style: urduText
          ? style.copyWith(fontFamily: nastaliq, height: 1.9)
          : style,
    );
  }

  String _shownValue(int i, AppLocalizations l10n) {
    if (_fields[i]['kind'] == 'signature') return l10n.scanSign;
    final value = _answers[i].text.trim();
    return value.isEmpty ? l10n.emptyAnswer : value;
  }

  // One box with what the user wrote in it. Tapping it opens that box.
  Widget _answerRow(int i, AppLocalizations l10n, {required bool editOnTap}) {
    final text = Theme.of(context).textTheme;
    final language = ref.watch(languageProvider);
    final current = _step == _Step.boxes && i == _at;
    return Semantics(
      button: true,
      selected: current,
      label: '${pick(_fields[i]['label'], language)}: ${_shownValue(i, l10n)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => setState(() {
          _at = i;
          if (editOnTap) _step = _Step.boxes;
        }),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: current ? AppColors.primaryTint : AppColors.card,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: current ? AppColors.primary : AppColors.border,
              width: current ? 2.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              Text(
                pick(_fields[i]['label'], language),
                style: text.bodySmall!.copyWith(color: AppColors.muted),
              ),
              _printed(_shownValue(i, l10n), text.labelLarge!),
            ],
          ),
        ),
      ),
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
      if (form != null)
        Text(pick(form['title'], language), style: text.titleMedium),
      // the explanation sits right above the box the user is filling in
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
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
                  child: Text(
                    '${_at + 1}/${_fields.length}  ${pick(label, language)}',
                    style: text.titleMedium,
                  ),
                ),
              ],
            ),
            Text(ltrNumbers(pick(help, language)), style: text.bodyLarge),
            if (example.isNotEmpty)
              Text(
                ltrNumbers('${l10n.exampleLabel}: $example'),
                style: text.labelLarge!.copyWith(color: AppColors.primary),
              ),
            Text(
              '${l10n.scanOnForm}:',
              style: text.bodySmall!.copyWith(color: AppColors.muted),
            ),
            _printed(field['printed'] as String, text.labelLarge!),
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
          formatters: _formatters(kind),
          hint: kind == 'date' ? l10n.scanPickDate : null,
          onTap: kind == 'date' ? () => _pickDate(_at) : null,
          // a date picked by mistake can be taken out again
          prefix: kind == 'date' && _answers[_at].text.isNotEmpty
              ? IconButton(
                  tooltip: l10n.scanClear,
                  icon: const Icon(LucideIcons.x),
                  onPressed: _answers[_at].clear,
                )
              : null,
          helper: _fromProfile.contains(_at) ? l10n.scanFromProfile : null,
          error: _problem(_at, l10n),
        ),
        if (kind != 'date')
          DarkhwastButton.secondary(
            label: l10n.scanSpeak,
            icon: LucideIcons.mic,
            onPressed: _listening ? null : () => _speak(_at),
          ),
      ],
      if (_fields.length > 1)
        TextButton(onPressed: _notThis, child: Text(l10n.scanNotThis)),
      Text(
        l10n.scanTip,
        style: text.bodySmall!.copyWith(color: AppColors.muted),
      ),
      for (var i = 0; i < _fields.length; i++)
        _answerRow(i, l10n, editOnTap: false),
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

  List<Widget> _confirmView(AppLocalizations l10n) {
    final text = Theme.of(context).textTheme;
    return [
      Text(l10n.scanSummary, style: text.titleMedium),
      Text(l10n.scanSummaryHint, style: text.bodyLarge),
      for (var i = 0; i < _fields.length; i++)
        _answerRow(i, l10n, editOnTap: true),
    ];
  }

  // The clean digital copy of the scanned form, drawn the same way as the PDF.
  List<Widget> _formView(AppLocalizations l10n) {
    final text = Theme.of(context).textTheme;
    final form = _filledForm;
    final values = _values;
    final kinds = {for (final field in _fields) field['id']: field['kind']};
    final rtl = form['direction'] == 'rtl';
    return [
      Text(l10n.scanFormTitle, style: text.titleMedium),
      Text(l10n.scanFormHint, style: text.bodyLarge),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
        ),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              for (final block in formBlocks(form))
                if (block['type'] == 'heading')
                  _printed(
                    '${block['text']}',
                    text.titleMedium!.copyWith(fontWeight: FontWeight.bold),
                    align: TextAlign.center,
                  )
                else if (block['type'] == 'text')
                  _printed('${block['text']}', text.bodyMedium!)
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 4,
                    children: [
                      _printed(
                        '${block['text']}',
                        text.bodyMedium!.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Container(
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black),
                        ),
                        child: kinds[block['field']] == 'signature'
                            ? const SizedBox()
                            : _printed(
                                values[block['field']] ?? '',
                                text.bodyLarge!,
                              ),
                      ),
                    ],
                  ),
            ],
          ),
        ),
      ),
      Text(
        l10n.scanCopyNote,
        style: text.bodySmall!.copyWith(color: AppColors.muted),
      ),
    ];
  }
}
