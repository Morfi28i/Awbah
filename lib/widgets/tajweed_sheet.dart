// T-51 tajweed: «صحّح تجويدك» — read one ayah aloud, hear back what a
// teacher would say about it (madd lengths, ghunnah, ikhfa, iqlab,
// qalqalah, shadda, vowels, dropped or added sounds), offline, on the device.
// Opened from the ayah menu (quran_reader.dart showAyahMenu).
//
// The five states: Empty (the model is not on the device yet: one consent
// tap), Loading (download / hearing), Ideal (every word fine), Partial (some
// words with remarks, or words not heard), Error (mic refused, no network,
// the download did not check out).
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../data/l10n.dart';
import '../data/quran.dart';
import '../services/audio.dart';
import '../services/tasmee/tajweed/log_mel.dart';
import '../services/tasmee/tajweed/tajweed_engine.dart';
import '../services/tasmee/tajweed/tajweed_listen.dart';
import '../services/tasmee/tajweed/tajweed_pack.dart';
import '../services/tasmee/tasmee_live.dart';
import '../theme.dart';
import 'ico.dart';
import 'motion.dart';

Future<void> showTajweedSheet(BuildContext context, Surah surah, int ayah) {
  if (TasmeeLive.I.showing) TasmeeLive.I.end(summary: false);
  Recitation.I.stop().ignore();
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.82,
      ),
      child: Sheet(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
        child: Flexible(
          child: _TajweedCheck(surah: surah, ayah: ayah),
        ),
      ),
    ),
  );
}

/// The app's words of an ayah (waqf marks are not words) and which of them
/// each reference word belongs to: in three ayat the phonetic reference
/// splits one written word in two (لَّوۡمَا ← لو ما، مَالِيَ ← ما لي).
List<String> tajweedAppWords(String text) => text
    .replaceAll(' ', ' ')
    .split(' ')
    .where((w) => w.isNotEmpty && !RegExp(r'^[ۖ-۞۩]+$').hasMatch(w))
    .toList();

int tajweedAppWordOf(int surah, int ayah, int refWord) {
  const merged = {
    (15, 7): 0,
    (27, 20): 3,
    (36, 22): 0,
  }; // the split word's first reference index
  final m = merged[(surah, ayah)];
  if (m == null || refWord <= m) return refWord;
  return refWord - 1;
}

enum _Stage {
  checking,
  needModel,
  downloading,
  idle,
  recording,
  hearing,
  result,
  error,
}

class _TajweedCheck extends StatefulWidget {
  const _TajweedCheck({required this.surah, required this.ayah});
  final Surah surah;
  final int ayah;
  @override
  State<_TajweedCheck> createState() => _TajweedCheckState();
}

class _TajweedCheckState extends State<_TajweedCheck> {
  var _stage = _Stage.checking;
  double _progress = 0;
  String _error = '';
  bool _micError = false;
  TajweedEngine? _engine;
  AudioRecorder? _rec;
  StreamSubscription<Uint8List>? _sub;
  final _pcm = BytesBuilder(copy: false);
  final _clock = Stopwatch();
  Timer? _tick;
  List<TajweedWord> _words = const [];
  late final List<String> _appWords = tajweedAppWords(
    widget.surah.ayat[widget.ayah - 1],
  );

  @override
  void initState() {
    super.initState();
    TajweedPack.ready().then((ok) {
      if (!mounted) return;
      if (ok) {
        _prepare();
      } else {
        setState(() => _stage = _Stage.needModel);
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _sub?.cancel();
    _rec?.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    setState(() {
      _stage = _Stage.downloading;
      _progress = 0;
    });
    try {
      _engine = await TajweedEngine.open(
        progress: (p) {
          if (mounted && (p - _progress).abs() > 0.01) {
            setState(() => _progress = p);
          }
        },
      );
      if (mounted) setState(() => _stage = _Stage.idle);
    } on TajweedPackException catch (e) {
      _fail(switch (e.error) {
        TajweedPackError.network => L10n.tr(
          'مقدرناش ننزّل الحزمة. اتأكد من النت وجرّب تاني.',
          'Couldn’t download the pack. Check your connection and try again.',
        ),
        TajweedPackError.corrupt => L10n.tr(
          'الملف اللي نزل مش مطابق، فاتمسح. جرّب تاني.',
          'The downloaded file didn’t check out, so it was deleted. Try again.',
        ),
        TajweedPackError.storage => L10n.tr(
          'مفيش مساحة كفاية على الجهاز.',
          'Not enough storage on this device.',
        ),
      });
    } catch (_) {
      _fail(
        L10n.tr(
          'الموديل مقدرش يشتغل على الجهاز ده.',
          'The model couldn’t run on this device.',
        ),
      );
    }
  }

  void _fail(String msg, {bool mic = false}) {
    if (!mounted) return;
    setState(() {
      _stage = _Stage.error;
      _error = msg;
      _micError = mic;
    });
  }

  /// Dev builds only (`--dart-define=AWBAH_TAJWEED_SELFTEST=true`): hear a
  /// 16 kHz mono WAV served next to the app instead of the microphone, so the
  /// whole path can be checked where no microphone is available. Compiled out
  /// of every normal build.
  static const _selfTest = bool.fromEnvironment('AWBAH_TAJWEED_SELFTEST');

  Future<void> _start() async {
    if (_selfTest) {
      final res = await http.get(Uri.base.resolve('/selftest.wav'));
      final b = res.bodyBytes;
      _pcm
        ..clear()
        ..add(Uint8List.sublistView(b, 44));
      setState(() => _stage = _Stage.recording);
      await _stop();
      return;
    }
    final rec = _rec ??= AudioRecorder();
    if (!await rec.hasPermission()) {
      _fail(
        L10n.tr(
          'أوبة محتاجة الميكروفون عشان تسمعك. الصوت بيتسمع على جهازك بس ومش بيتسجّل.',
          'AWBAH needs the microphone to hear you. The sound stays on your device and is not saved.',
        ),
        mic: true,
      );
      return;
    }
    _pcm.clear();
    final stream = await rec.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: melSampleRate,
        numChannels: 1,
      ),
    );
    _sub = stream.listen(_pcm.add);
    _clock
      ..reset()
      ..start();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      if (_clock.elapsed.inSeconds >= 180) {
        _stop();
      } else {
        setState(() {});
      }
    });
    setState(() => _stage = _Stage.recording);
  }

  Future<void> _stop() async {
    _tick?.cancel();
    _clock.stop();
    if (!_selfTest) await _rec?.stop();
    await _sub?.cancel();
    _sub = null;
    final bytes = _pcm.takeBytes();
    if (bytes.length < melSampleRate) {
      // under half a second: nothing to judge
      setState(() => _stage = _Stage.idle);
      return;
    }
    setState(() => _stage = _Stage.hearing);
    final pcm = Int16List.view(
      bytes.buffer,
      bytes.offsetInBytes,
      bytes.lengthInBytes ~/ 2,
    );
    final audio = Float32List(pcm.length);
    for (var i = 0; i < pcm.length; i++) {
      audio[i] = pcm[i] / 32768.0;
    }
    try {
      final words = await _engine!.check(widget.surah.n, widget.ayah, audio);
      if (!mounted) return;
      setState(() {
        _words = words;
        _stage = _Stage.result;
      });
    } catch (e) {
      if (kDebugMode) debugPrint('tajweed: $e');
      _fail(
        L10n.tr(
          'حصلت مشكلة وإحنا بنسمع. جرّب تاني.',
          'Something went wrong while listening. Try again.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = Column(
      children: [
        Text(
          L10n.tr('صحّح تجويدك', 'Check your tajweed'),
          style: SK.t(18, w: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          '${L10n.tr('سورة ${widget.surah.name}', 'Surah ${widget.surah.displayName}')}${L10n.sep}'
          '${L10n.tr('الآية ${arabicDigits(widget.ayah)}', 'Ayah ${widget.ayah}')}',
          style: SK.t(12.5, c: SK.text3),
        ),
        const SizedBox(height: 16),
      ],
    );
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: KeyedSubtree(key: ValueKey(_stage), child: _body()),
          ),
        ],
      ),
    );
  }

  Widget _ayahText({bool marked = false}) {
    final spans = <InlineSpan>[];
    final notes = <int, List<TajweedNote>>{};
    if (marked) {
      for (final w in _words) {
        if (w.notes.isEmpty) continue;
        (notes[tajweedAppWordOf(widget.surah.n, widget.ayah, w.index)] ??= [])
            .addAll(w.notes);
      }
    }
    for (var i = 0; i < _appWords.length; i++) {
      final n = notes[i];
      final color = n == null
          ? (marked ? SK.pearl : SK.text2)
          : (n.any((x) => x.clear) ? SK.danger : SK.candle);
      spans.add(
        TextSpan(
          text: _appWords[i],
          style: TextStyle(color: color),
        ),
      );
      if (i < _appWords.length - 1) spans.add(const TextSpan(text: ' '));
    }
    return Text.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      style: const TextStyle(
        fontFamily: SK.quran,
        fontFamilyFallback: [SK.uthman, SK.naskh],
        fontSize: 24,
        height: 1.9,
      ),
    );
  }

  Widget _note(String text, {Color? c}) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: SK.t(12.5, c: c ?? SK.text3, h: 1.55),
    ),
  );

  Widget _mic({
    required bool live,
    required VoidCallback onTap,
    required String label,
  }) => Column(
    children: [
      const SizedBox(height: 18),
      Semantics(
        button: true,
        label: label,
        child: PressScale(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (live ? SK.danger : SK.candle).withValues(alpha: 0.16),
              border: Border.all(
                color: (live ? SK.danger : SK.candle).withValues(alpha: 0.7),
                width: 1.2,
              ),
              boxShadow: live
                  ? [
                      BoxShadow(
                        color: SK.danger.withValues(alpha: 0.35),
                        blurRadius: 26,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: live
                  ? Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: SK.danger,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    )
                  : Ico('mic', size: 30, color: SK.candle),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text(label, style: SK.t(14, w: FontWeight.w600)),
    ],
  );

  Widget _body() {
    switch (_stage) {
      case _Stage.checking:
        return const SizedBox(height: 120);
      case _Stage.needModel:
        return Column(
          children: [
            _ayahText(),
            _note(
              L10n.tr(
                'اقرا الآية بصوتك، وأوبة تقولك على المدود والغنة والإخفاء والقلقلة والشدة والحركات، كلمة كلمة. بيشتغل على جهازك من غير نت، والصوت ما بيتسجّلش ولا بيطلع برّه.',
                'Read the ayah aloud and AWBAH tells you about madd, ghunnah, ikhfaʾ, qalqalah, shadda and vowels, word by word. It runs on your device without internet; your voice is never saved or sent.',
              ),
              c: SK.text2,
            ),
            const SizedBox(height: 16),
            PearlButton(
              L10n.tr(
                'نزّل حزمة التجويد (${arabicDigits(TajweedModel.megabytes)} م.ب) مرة واحدة',
                'Download the tajweed pack (${TajweedModel.megabytes} MB), once',
              ),
              onTap: _prepare,
            ),
          ],
        );
      case _Stage.downloading:
        return Column(
          children: [
            _ayahText(),
            const SizedBox(height: 22),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                minHeight: 5,
                color: SK.candle,
                backgroundColor: SK.candle.withValues(alpha: 0.15),
              ),
            ),
            _note(
              _progress > 0 && _progress < 1
                  ? L10n.tr(
                      'بننزّل الحزمة… ${arabicDigits((_progress * 100).round())}٪',
                      'Downloading the pack… ${(_progress * 100).round()}%',
                    )
                  : L10n.tr('بنجهّز…', 'Getting ready…'),
            ),
          ],
        );
      case _Stage.idle:
        return Column(
          children: [
            _ayahText(),
            _mic(
              live: false,
              onTap: _start,
              label: L10n.tr('اقرا الآية', 'Read the ayah'),
            ),
            _note(
              L10n.tr(
                'اقرا براحتك، ولما تخلّص دوس تاني.',
                'Take your time; tap again when you finish.',
              ),
            ),
          ],
        );
      case _Stage.recording:
        final s = _clock.elapsed.inSeconds;
        final t =
            '${uiDigits(s ~/ 60)}:${s % 60 < 10 ? uiDigits(0) : ''}${uiDigits(s % 60)}';
        return Column(
          children: [
            _ayahText(),
            _mic(live: true, onTap: _stop, label: L10n.tr('خلّصت', 'Done')),
            _note(L10n.tr('بسمعك… $t', 'Listening… $t')),
          ],
        );
      case _Stage.hearing:
        return Column(
          children: [
            _ayahText(),
            const SizedBox(height: 26),
            CircularProgressIndicator(color: SK.candle),
            _note(L10n.tr('بنراجع قرايتك…', 'Reviewing your recitation…')),
          ],
        );
      case _Stage.result:
        return _result();
      case _Stage.error:
        return Column(
          children: [
            Ico('info', size: 28, color: SK.danger),
            _note(_error, c: SK.text2),
            const SizedBox(height: 16),
            PearlButton(
              _micError
                  ? L10n.tr('افتح الإعدادات', 'Open settings')
                  : L10n.tr('جرّب تاني', 'Try again'),
              onTap: () {
                if (_micError) {
                  openAppSettings();
                  setState(() => _stage = _Stage.idle);
                } else if (_engine == null) {
                  _prepare();
                } else {
                  setState(() => _stage = _Stage.idle);
                }
              },
            ),
          ],
        );
    }
  }

  Widget _result() {
    final withNotes = _words.where((w) => w.notes.isNotEmpty).toList();
    final madd = [for (final w in _words) ...w.madd];
    final clean = withNotes.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ayahText(marked: true),
        const SizedBox(height: 12),
        Text(
          clean
              ? L10n.tr(
                  'ما شاء الله، كل الكلمات سليمة ✓',
                  'Masha’Allah, every word was right ✓',
                )
              : L10n.tr(
                  '${arabicDigits(withNotes.length)} من ${arabicDigits(_words.length)} كلمات محتاجة انتباه',
                  '${withNotes.length} of ${_words.length} words need attention',
                ),
          textAlign: TextAlign.center,
          style: SK.t(
            14.5,
            w: FontWeight.w600,
            c: clean ? SK.pearl : SK.candle,
          ),
        ),
        if (madd.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (rule, n) in madd)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: SK.lilac.withValues(alpha: 0.35),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    '${maddName(rule)}: ${uiDigits(n)}',
                    style: SK.t(11.5, c: SK.text2),
                  ),
                ),
            ],
          ),
        ],
        for (final w in withNotes)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: w.notes.any((n) => n.clear)
                          ? SK.danger
                          : SK.candle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _appWords[tajweedAppWordOf(
                          widget.surah.n,
                          widget.ayah,
                          w.index,
                        ).clamp(0, _appWords.length - 1)],
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: SK.quran,
                          fontFamilyFallback: [SK.uthman],
                          fontSize: 19,
                        ),
                      ),
                      for (final n in w.notes)
                        Text(n.text, style: SK.t(12.5, c: SK.text2, h: 1.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        PearlButton(L10n.tr('اقرا تاني', 'Read again'), onTap: _start),
        _note(
          L10n.tr(
            'الملاحظات من موديل مفتوح المصدر (HisnLabs) وممكن يغلط؛ الشيخ المتقن هو المرجع.',
            'Remarks come from an open-source model (HisnLabs) and can be wrong; a qualified teacher is the reference.',
          ),
        ),
      ],
    );
  }
}
