// T-102: «إخفاء الكلمات». A passage whose words go a few at a time, in five
// steps, until it is said from memory. No microphone: it works anywhere.

import 'dart:ui' as ui show TextBox;

import 'package:material_ui/material_ui.dart';

import '../../data/l10n.dart';
import '../../data/quran.dart';
import '../../services/haptics.dart';
import '../../services/hifz/ayah_words.dart';
import '../../services/hifz/fade.dart';
import '../../services/tasmee/tasmee_review.dart';
import '../../theme.dart';
import '../../widgets/pro_list.dart';
import '../../widgets/tasmee_review.dart' show ayatCount;
import '../more.dart';
import '../quran_screens.dart' show openReview;
import 'passage_picker.dart';

class FadeScreen extends StatefulWidget {
  const FadeScreen({super.key, this.surah, this.ayah});

  /// Where to begin (from an ayah's menu); otherwise where the reader stopped.
  final int? surah, ayah;

  /// A passage longer than this is not learnt in one sitting.
  static const maxAyat = 20;

  @override
  State<FadeScreen> createState() => _FadeScreenState();
}

class _FadeScreenState extends State<FadeScreen> {
  List<Surah> all = [];
  bool _failed = false;
  int surah = 114, from = 1, to = 1, stage = 0;

  /// Words tapped open at this stage, and the ayat that needed it at the last.
  final open = <(int, int)>{};
  final peeked = <int>{};
  bool _added = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final a = await Quran.load();
      if (!mounted) return;
      final mark = ReadMark.notifier.value;
      setState(() {
        all = a;
        surah = widget.surah ?? mark?.s ?? 114;
        from = widget.ayah ?? (widget.surah == null ? mark?.a ?? 1 : 1);
        from = from.clamp(1, all[surah - 1].ayat.length);
        to = (from + 4).clamp(from, all[surah - 1].ayat.length);
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _stage(int i) => setState(() {
    stage = i.clamp(0, Fade.stages - 1);
    open.clear();
    peeked.clear();
    _added = false;
  });

  void _passage(int s, int f, int t) {
    surah = s;
    from = f;
    to = t;
    _stage(0);
  }

  void _tap(int ayah, int word) {
    if (!open.add((ayah, word))) return;
    Haptics.selectionClick();
    setState(() {
      if (stage == Fade.stages - 1) peeked.add(ayah);
    });
  }

  static List<(String, String)> get _names => [
    (
      L10n.tr(
        'اقرا المقطع كذا مرة وانت شايفه كله.',
        'Read the passage a few times with every word there.',
      ),
      L10n.tr('كله ظاهر', 'All shown'),
    ),
    (
      L10n.tr(
        'ربع الكلمات اختفى. كمّلها من حفظك.',
        'A quarter of the words are gone. Fill them from memory.',
      ),
      L10n.tr('ربع مخفي', 'A quarter hidden'),
    ),
    (
      L10n.tr('نص الكلمات اختفى.', 'Half of the words are gone.'),
      L10n.tr('نص مخفي', 'Half hidden'),
    ),
    (
      L10n.tr(
        'فاضل أول كلمة من كل آية بس.',
        'Only the first word of each ayah is left.',
      ),
      L10n.tr('أول كلمة بس', 'First word only'),
    ),
    (
      L10n.tr('قول المقطع كله من حفظك.', 'Say the whole passage by heart.'),
      L10n.tr('كله مخفي', 'All hidden'),
    ),
  ];

  @override
  Widget build(BuildContext context) => FeaturePage(
    title: L10n.tr('إخفاء الكلمات', 'Hide the words'),
    image: 'assets/bg/quran.jpg',
    child: _failed
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                L10n.tr(
                  'ماعرفناش نفتح المصحف.',
                  'The Mushaf could not be opened.',
                ),
                style: SK.t(14, c: SK.text2),
              ),
              const SizedBox(height: 14),
              GlassButton(L10n.tr('جرّب تاني', 'Try again'), onTap: _load),
            ],
          )
        : all.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator(color: SK.candle)),
          )
        : _body(),
  );

  Widget _body() {
    final s = all[surah - 1];
    final last = stage == Fade.stages - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProGroup(
          inset: 0,
          children: [
            ChoiceRow(
              label: L10n.tr('السورة', 'Surah'),
              value: s.displayName,
              onTap: () async {
                final n = await pickSurah(context, all, surah);
                if (n == null || !mounted || n == surah) return;
                _passage(n, 1, all[n - 1].ayat.length.clamp(1, 5));
              },
            ),
            ChoiceRow(
              label: L10n.tr('المقطع', 'Passage'),
              value: from == to
                  ? L10n.tr('آية ${uiDigits(from)}', 'Ayah $from')
                  : L10n.tr(
                      'من آية ${uiDigits(from)} لآية ${uiDigits(to)}',
                      'Ayah $from to $to',
                    ),
              onTap: () async {
                final r = await pickAyat(
                  context,
                  s,
                  from: from,
                  to: to,
                  max: FadeScreen.maxAyat,
                );
                if (r != null && mounted) _passage(surah, r.$1, r.$2);
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        _steps(),
        const SizedBox(height: 10),
        Text(_names[stage].$1, style: SK.t(13.5, c: SK.text2, h: 1.5)),
        if (stage > 0)
          Text(
            L10n.tr('المس مكان أي كلمة تشوفها.', 'Tap a gap to see its word.'),
            style: SK.t(12.5, c: SK.text3, h: 1.5),
          ),
        const SizedBox(height: 14),
        for (var a = from; a <= to; a++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: FadeAyah(
              key: ValueKey((surah, a)),
              surah: surah,
              ayah: a,
              text: s.ayat[a - 1],
              stage: stage,
              open: {
                for (final (x, w) in open)
                  if (x == a) w,
              },
              onTap: (w) => _tap(a, w),
            ),
          ),
        const SizedBox(height: 14),
        if (last) ...[
          if (peeked.isNotEmpty) ...[
            GlassButton(
              _added
                  ? L10n.tr('اتضافت، وهترجعلك بكرة', 'Added, back tomorrow')
                  : L10n.tr(
                      'ضيف ${ayatCount(peeked.length)} للمراجعة',
                      'Add ${ayatCount(peeked.length)} to your review',
                    ),
              onTap: _added
                  ? null
                  : () {
                      TasmeeReview.record(
                        surah,
                        slipped: [...peeked],
                        clean: const [],
                      ).ignore();
                      setState(() => _added = true);
                    },
            ),
            const SizedBox(height: 10),
          ],
          PearlButton(
            L10n.tr('سمّعها', 'Recite it'),
            onTap: () =>
                openReview(context, (surah: surah, from: from, to: to)),
          ),
          const SizedBox(height: 10),
          GlassButton(
            L10n.tr('من الأول', 'Start over'),
            onTap: () => _stage(0),
          ),
        ] else
          PearlButton(
            L10n.tr('اخفي أكتر', 'Hide more'),
            onTap: () => _stage(stage + 1),
          ),
      ],
    );
  }

  /// The five steps; any of them can be gone back to.
  Widget _steps() => Row(
    children: [
      for (var i = 0; i < Fade.stages; i++)
        Expanded(
          child: Semantics(
            button: true,
            selected: i == stage,
            label: _names[i].$2,
            excludeSemantics: true,
            onTap: () => _stage(i),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Haptics.selectionClick();
                _stage(i);
              },
              child: SizedBox(
                height: 48,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: i <= stage ? SK.candle : SK.track,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      uiDigits(i + 1),
                      style: SK.t(
                        12.5,
                        w: i == stage ? FontWeight.w700 : FontWeight.w400,
                        c: i == stage ? SK.candle : SK.text2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

/// One ayah with some words hidden. A hidden word keeps its own room, so no
/// line moves from step to step; a quiet line marks its place, and its stop
/// sign stays, for it belongs to the reading.
class FadeAyah extends StatelessWidget {
  const FadeAyah({
    super.key,
    required this.surah,
    required this.ayah,
    required this.text,
    required this.stage,
    required this.open,
    required this.onTap,
  });
  final int surah, ayah, stage;
  final String text;
  final Set<int> open;
  final ValueChanged<int> onTap;

  /// The signs of stopping: صلى، قلى، مـ، لا، ج، ∴
  static final _stop = RegExp('[\u06D6-\u06DB]');

  @override
  Widget build(BuildContext context) {
    // the ayah as it is written, cut at its spaces; a sign that stands alone
    // (۞) is not a word and never hides
    final parts = text.replaceAll('\u00a0', ' ').split(' ')
      ..removeWhere((w) => w.isEmpty);
    final word = <int?>[];
    var n = 0;
    for (final p in parts) {
      word.add(wordLetters(p).isEmpty ? null : n++);
    }
    bool gone(int i) => switch (word[i]) {
      final int w =>
        !open.contains(w) &&
            Fade.hidden(stage, surah: surah, ayah: ayah, word: w, words: n),
      _ => false,
    };

    final style = SK.q(25, h: 2.1);
    final spans = <InlineSpan>[], ranges = <(int, int)>[];
    var at = 0;
    for (final (i, p) in parts.indexed) {
      ranges.add((at, at + p.length));
      final opened = open.contains(word[i]);
      spans
        ..add(
          TextSpan(
            text: p,
            style: gone(i)
                ? const TextStyle(color: Color(0x00000000))
                : opened
                ? TextStyle(color: SK.candle)
                : null,
          ),
        )
        ..add(const TextSpan(text: ' '));
      at += p.length + 1;
    }
    spans.add(
      TextSpan(
        text: '﴿${arabicDigits(ayah)}﴾',
        style: TextStyle(color: SK.lilac),
      ),
    );

    final hidden = [
      for (var i = 0; i < parts.length; i++)
        if (gone(i)) i,
    ];
    return Semantics(
      // a hidden word is not read out
      label: [
        for (var i = 0; i < parts.length; i++)
          gone(i) ? L10n.tr('كلمة مخفية', 'hidden word') : parts[i],
      ].join(' '),
      textDirection: TextDirection.rtl,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final painter = TextPainter(
            text: TextSpan(style: style, children: spans),
            textDirection: TextDirection.rtl,
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(minWidth: box.maxWidth, maxWidth: box.maxWidth);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              for (final i in hidden) {
                final (s, e) = ranges[i];
                for (final b in painter.getBoxesForSelection(
                  TextSelection(baseOffset: s, extentOffset: e),
                )) {
                  if (b.toRect().inflate(4).contains(d.localPosition)) {
                    onTap(word[i]!);
                    return;
                  }
                }
              }
            },
            child: CustomPaint(
              size: Size(box.maxWidth, painter.height),
              painter: _FadePainter(
                painter,
                [
                  for (final i in hidden)
                    (ranges[i].$1, ranges[i].$2, _stop.stringMatch(parts[i])),
                ],
                SK.text3.withValues(alpha: 0.55),
                style.copyWith(color: SK.text2),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FadePainter extends CustomPainter {
  _FadePainter(this.text, this.gaps, this.line, this.sign);
  final TextPainter text;
  final List<(int, int, String?)> gaps;
  final Color line;
  final TextStyle sign;

  @override
  void paint(Canvas canvas, Size size) {
    text.paint(canvas, Offset.zero);
    final metrics = text.computeLineMetrics();
    final p = Paint()
      ..color = line
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (final (s, e, stop) in gaps) {
      final List<ui.TextBox> boxes = text.getBoxesForSelection(
        TextSelection(baseOffset: s, extentOffset: e),
      );
      for (final (i, b) in boxes.indexed) {
        final r = b.toRect();
        final base = metrics
            .where((m) => m.baseline > r.top && m.baseline < r.bottom)
            .map((m) => m.baseline)
            .firstOrNull;
        final y = (base ?? r.center.dy) + 5;
        if (r.width > 8) {
          canvas.drawLine(Offset(r.left + 3, y), Offset(r.right - 3, y), p);
        }
        if (stop != null && i == boxes.length - 1) {
          final m = TextPainter(
            text: TextSpan(text: '\u00a0$stop', style: sign),
            textDirection: TextDirection.rtl,
          )..layout();
          final own = m.computeLineMetrics().first.baseline;
          m.paint(canvas, Offset(r.left, (base ?? r.center.dy) - own));
        }
      }
    }
  }

  @override
  bool shouldRepaint(_FadePainter o) => true;
}
