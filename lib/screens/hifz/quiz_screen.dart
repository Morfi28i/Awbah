// T-101: «كمّل الآية». Ten questions from a surah, a juz, or the ayat that
// slipped before. A wrong choice is never written into the ayah: the right
// words are, and the wrong ones say which surah they come from.

import 'package:material_ui/material_ui.dart';

import '../../data/l10n.dart';
import '../../data/quran.dart';
import '../../services/haptics.dart';
import '../../services/hifz/ayah_words.dart';
import '../../services/hifz/quiz.dart';
import '../../services/tasmee/tasmee_review.dart';
import '../../theme.dart';
import '../../widgets/ico.dart';
import '../../widgets/motion.dart';
import '../../widgets/pro_list.dart';
import '../../widgets/tasmee_review.dart' show ayatCount;
import '../more.dart';
import 'passage_picker.dart';

enum _From { surah, juz, slipped }

class HifzQuizScreen extends StatefulWidget {
  const HifzQuizScreen({super.key, @visibleForTesting this.quiz});

  /// A quiz with a known order, for the tests.
  final HifzQuiz? quiz;
  @override
  State<HifzQuizScreen> createState() => _HifzQuizScreenState();
}

class _HifzQuizScreenState extends State<HifzQuizScreen> {
  /// The last choice, for the next round.
  static bool _alike = false;
  static _From _from = _From.surah;
  static int _surah = 0, _juz = 30;

  List<Surah> all = [];
  HifzQuiz? quiz;
  bool _failed = false;

  /// Nothing to ask in the chosen place.
  bool _none = false;
  List<QuizQuestion>? round;
  int at = 0;
  int? picked;
  final wrong = <int>[]; // ayat answered wrong this round
  final _next = GlobalKey();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final a = await Quran.load();
      await QuranMeta.load();
      await TasmeeReview.load();
      final q = widget.quiz ?? HifzQuiz(await AyahWords.load());
      // where the reader stopped is the likeliest surah to be working on
      if (_surah == 0) _surah = ReadMark.notifier.value?.s ?? 114;
      if (!mounted) return;
      setState(() {
        all = a;
        quiz = q;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  List<int> _scope() {
    final x = quiz!.x;
    switch (_from) {
      case _From.surah:
        return [
          for (var i = 1; i <= x.surahs[_surah - 1]; i++) x.at(_surah, i),
        ];
      case _From.juz:
        final (s, a) = QuranMeta.juzs[_juz - 1];
        final end = _juz == 30
            ? x.length
            : x.at(QuranMeta.juzs[_juz].$1, QuranMeta.juzs[_juz].$2);
        return [for (var i = x.at(s, a); i < end; i++) i];
      case _From.slipped:
        return [
          for (final i in TasmeeReview.items.value)
            if (i.ayah <= x.surahs[i.surah - 1]) x.at(i.surah, i.ayah),
        ];
    }
  }

  void _start() {
    final qs = quiz!.make(_scope(), alike: _alike);
    setState(() {
      _none = qs.isEmpty;
      round = qs.isEmpty ? null : qs;
      at = 0;
      picked = null;
      wrong.clear();
    });
  }

  void _pick(int i) {
    if (picked != null) return;
    final q = round![at];
    final ok = i == q.right;
    ok ? Haptics.selectionClick() : Haptics.mediumImpact();
    setState(() {
      picked = i;
      if (!ok) wrong.add(q.answer.ayah);
    });
    if (!ok) {
      final (s, a) = quiz!.x.place(q.answer.ayah);
      TasmeeReview.record(s, slipped: [a], clean: const []).ignore();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _next.currentContext;
      if (c == null) return;
      Scrollable.ensureVisible(
        c,
        alignment: 0.95,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  String _where(int ayah) {
    final (s, a) = quiz!.x.place(ayah);
    return '${all[s - 1].displayName} ${uiDigits(a)}';
  }

  @override
  Widget build(BuildContext context) => FeaturePage(
    title: L10n.tr('كمّل الآية', 'Complete the ayah'),
    image: 'assets/bg/quran.jpg',
    child: _failed
        ? _message(
            L10n.tr('ماعرفناش نفتح المصحف.', 'The Mushaf could not be opened.'),
            L10n.tr('جرّب تاني', 'Try again'),
            _load,
          )
        : quiz == null
        ? Padding(
            padding: const EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator(color: SK.candle)),
          )
        : round == null
        ? _choose()
        : at < round!.length
        ? _question(round![at])
        : _result(),
  );

  Widget _message(String text, String button, VoidCallback onTap) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(text, style: SK.t(14, c: SK.text2, h: 1.6)),
      const SizedBox(height: 14),
      GlassButton(button, onTap: onTap),
    ],
  );

  // ---- before the round ----

  Widget _choose() {
    final empty = _from == _From.slipped && TasmeeReview.items.value.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiquidGlassSegment(
          labels: [
            L10n.tr('كمّل الآية', 'Complete the ayah'),
            L10n.tr('المتشابهات', 'Look-alikes'),
          ],
          selected: _alike ? 1 : 0,
          onChanged: (i) => setState(() {
            _alike = i == 1;
            _none = false;
          }),
        ),
        const SizedBox(height: 12),
        Text(
          _alike
              ? L10n.tr(
                  'كلمات متكررة في أكتر من آية، وكل آية بتكمّل بشكل. اختار تكملة الآية المكتوب اسمها.',
                  'The same words stand in more than one ayah, and each goes on its own way. Choose how the named ayah goes on.',
                )
              : L10n.tr(
                  'بنقف في نص الآية أو في آخرها، وانت تختار اللي بعدها.',
                  'We stop inside an ayah or at its end, and you choose what comes next.',
                ),
          style: SK.t(13, c: SK.text2, h: 1.6),
        ),
        const SizedBox(height: 18),
        LiquidGlassSegment(
          labels: [
            L10n.tr('سورة', 'Surah'),
            L10n.tr('جزء', 'Juz'),
            L10n.tr('غلطاتي', 'My mistakes'),
          ],
          selected: _from.index,
          onChanged: (i) => setState(() {
            _from = _From.values[i];
            _none = false;
          }),
        ),
        const SizedBox(height: 10),
        if (_from == _From.slipped)
          Text(
            empty
                ? L10n.tr(
                    'لسه مفيش آيات غلطت فيها. الآيات بتتسجل هنا من التسميع ومن الأسئلة دي.',
                    'No ayat you slipped in yet. They come here from reciting and from these questions.',
                  )
                : L10n.tr(
                    '${ayatCount(TasmeeReview.items.value.length)} في المراجعة',
                    '${ayatCount(TasmeeReview.items.value.length)} in your review',
                  ),
            style: SK.t(13.5, c: SK.text2, h: 1.6),
          )
        else
          ProGroup(
            inset: 0,
            children: [
              _from == _From.surah
                  ? ChoiceRow(
                      label: L10n.tr('السورة', 'Surah'),
                      value: all[_surah - 1].displayName,
                      onTap: () async {
                        final n = await pickSurah(context, all, _surah);
                        if (n != null && mounted) {
                          setState(() {
                            _surah = n;
                            _none = false;
                          });
                        }
                      },
                    )
                  : ChoiceRow(
                      label: L10n.tr('الجزء', 'Juz'),
                      value: uiDigits(_juz),
                      onTap: () async {
                        final n = await pickNumber(
                          context,
                          title: L10n.tr('اختار الجزء', 'Choose a juz'),
                          names: [
                            for (final (i, (s, a)) in QuranMeta.juzs.indexed)
                              L10n.tr(
                                'الجزء ${uiDigits(i + 1)}، من ${all[s - 1].displayName} ${uiDigits(a)}',
                                'Juz ${i + 1}, from ${all[s - 1].displayName} $a',
                              ),
                          ],
                          selected: _juz,
                        );
                        if (n != null && mounted) {
                          setState(() {
                            _juz = n;
                            _none = false;
                          });
                        }
                      },
                    ),
            ],
          ),
        if (_none) ...[
          const SizedBox(height: 12),
          Text(
            _alike
                ? L10n.tr(
                    'مفيش آيات متشابهة كفاية هنا. جرّب سورة أطول أو جزء كامل.',
                    'There are no look-alikes to ask about here. Try a longer surah or a whole juz.',
                  )
                : L10n.tr(
                    'الآيات دي قصيرة على الأسئلة. اختار سورة أو جزء.',
                    'These ayat are too short to ask about. Choose a surah or a juz.',
                  ),
            style: SK.t(13.5, c: SK.pearl, h: 1.6),
          ),
        ],
        const SizedBox(height: 18),
        PearlButton(
          L10n.tr('ابدأ الأسئلة', 'Start the questions'),
          onTap: empty ? null : _start,
        ),
      ],
    );
  }

  // ---- a question ----

  Widget _question(QuizQuestion q) {
    final x = quiz!.x;
    final (s, a) = x.place(q.ayah);
    final shown = x.words[q.ayah].sublist(q.start, q.cut).join(' ');
    final before = a > 1 && q.kind != QuizKind.after
        ? x.words[q.ayah - 1]
        : const <String>[];
    final done = picked != null;
    final ink = TextStyle(color: SK.lilac);
    return Column(
      key: ValueKey(at),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _where(q.ayah),
                style: SK.t(15, w: FontWeight.w700, c: SK.candle),
              ),
            ),
            Text(
              L10n.tr(
                '${uiDigits(at + 1)} من ${uiDigits(round!.length)}',
                '${at + 1} of ${round!.length}',
              ),
              style: SK.t(13, c: SK.text2),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: (at + (done ? 1 : 0)) / round!.length,
            minHeight: 4,
            color: SK.candle,
            backgroundColor: SK.track,
          ),
        ),
        const SizedBox(height: 16),
        if (before.isNotEmpty) ...[
          Text(
            '${before.length > 10 ? '… ' : ''}${before.sublist(before.length > 10 ? before.length - 10 : 0).join(' ')} ﴿${arabicDigits(a - 1)}﴾',
            textDirection: TextDirection.rtl,
            style: SK.q(17, c: SK.text3, h: 1.9),
          ),
          const SizedBox(height: 6),
        ],
        Text.rich(
          TextSpan(
            children: [
              if (q.start > 0) TextSpan(text: '…\u00A0', style: ink),
              TextSpan(text: shown),
              if (q.kind == QuizKind.after)
                TextSpan(text: ' ﴿${arabicDigits(a)}﴾', style: ink),
              // only ever the right words
              done
                  ? TextSpan(
                      text: ' ${q.answer.text}',
                      style: TextStyle(color: SK.candle),
                    )
                  : TextSpan(text: '\u00A0…', style: ink),
            ],
          ),
          textDirection: TextDirection.rtl,
          style: SK.q(24),
        ),
        const SizedBox(height: 14),
        Text(
          q.kind == QuizKind.after
              ? L10n.tr(
                  'الآية اللي بعدها بتبدأ بإيه؟',
                  'How does the next ayah begin?',
                )
              : L10n.tr('الآية بتكمّل بإيه؟', 'How does it go on?'),
          style: SK.t(13.5, c: SK.text2),
        ),
        const SizedBox(height: 10),
        for (final (i, o) in q.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _option(q, i, o),
          ),
        if (done) ...[
          const SizedBox(height: 8),
          if (picked != q.right)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                L10n.tr(
                  'هترجعلك بكرة في مراجعة الغلطات.',
                  'It comes back tomorrow in your review.',
                ),
                style: SK.t(12.5, c: SK.text2),
              ),
            ),
          PearlButton(
            key: _next,
            at + 1 < round!.length
                ? L10n.tr('السؤال اللي بعده', 'Next question')
                : L10n.tr('شوف النتيجة', 'See how it went'),
            onTap: () => setState(() {
              at++;
              picked = null;
            }),
          ),
        ],
      ],
    );
  }

  Widget _option(QuizQuestion q, int i, QuizOption o) {
    final done = picked != null;
    final right = done && i == q.right, bad = done && i == picked && !right;
    final edge = right
        ? SK.candle
        : bad
        ? SK.danger
        : SK.glassBorder;
    return Semantics(
      button: !done,
      hint: right
          ? L10n.tr('الإجابة الصح', 'The right answer')
          : bad
          ? L10n.tr('مش دي', 'Not this one')
          : null,
      excludeSemantics: true,
      onTap: done ? null : () => _pick(i),
      child: PressScale(
        onTap: done ? null : () => _pick(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: right ? SK.candle.withValues(alpha: 0.14) : SK.surfaceSoft,
            border: Border.all(color: edge, width: right || bad ? 1.4 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                textDirection: TextDirection.rtl,
                children: [
                  Expanded(
                    child: Text(
                      o.text,
                      textDirection: TextDirection.rtl,
                      style: SK.q(
                        20,
                        h: 1.95,
                        c: done && !right && !bad ? SK.text3 : SK.pearl,
                      ),
                    ),
                  ),
                  if (right || bad)
                    Ico(right ? 'check' : 'close', size: 17, color: edge),
                ],
              ),
              if (bad)
                Text(
                  L10n.tr(
                    'دي من ${_where(o.ayah)}',
                    'This is from ${_where(o.ayah)}',
                  ),
                  style: SK.t(12, c: SK.text2, h: 1.6),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- after the round ----

  Widget _result() {
    final n = round!.length, ok = n - wrong.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          L10n.tr(
            '${uiDigits(ok)} صح من ${uiDigits(n)}',
            '$ok right out of $n',
          ),
          style: SK.t(26, w: FontWeight.w300),
        ),
        const SizedBox(height: 8),
        Text(
          wrong.isEmpty
              ? L10n.tr(
                  'من غير ولا غلطة. ربنا يثبّتها في قلبك.',
                  'Not one mistake. May Allah keep it in your heart.',
                )
              : L10n.tr(
                  'الآيات دي اتضافت لمراجعة الغلطات، وهترجعلك بكرة:',
                  'These ayat are in your review now, and come back tomorrow:',
                ),
          style: SK.t(14, c: SK.text2, h: 1.6),
        ),
        if (wrong.isNotEmpty) ...[
          const SizedBox(height: 12),
          ProGroup(
            inset: 0,
            children: [
              for (final a in {...wrong})
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(_where(a), style: SK.t(12.5, c: SK.candle)),
                      Text(
                        x(a),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: SK.q(18, h: 1.9),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        PearlButton(L10n.tr('جولة كمان', 'Another round'), onTap: _start),
        const SizedBox(height: 10),
        GlassButton(
          L10n.tr('غيّر السورة أو النوع', 'Change the surah or kind'),
          onTap: () => setState(() => round = null),
        ),
      ],
    );
  }

  String x(int a) => quiz!.x.words[a].join(' ');
}
