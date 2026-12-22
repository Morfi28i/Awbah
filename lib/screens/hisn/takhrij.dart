part of '../hisn.dart';

/// Favourite toggle: an 8-point star (AWBAH's motif) that fills with candle light.
class _FavStar extends CustomPainter {
  _FavStar(this.v);
  final double v;
  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2, cy = s.height / 2;
    final r = s.width / 2 * (0.86 + 0.14 * v);
    final p = Path();
    for (var k = 0; k < 16; k++) {
      final rr = k.isEven ? r : r * 0.62;
      final a = -math.pi / 2 + k * math.pi / 8 + v * math.pi / 8;
      final o = Offset(cx + rr * math.cos(a), cy + rr * math.sin(a));
      k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p.close();
    if (v > 0.01) {
      c.drawPath(
        p,
        Paint()..color = SK.candle.withValues(alpha: v.clamp(0.0, 1.0)),
      );
    }
    c.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Color.lerp(SK.text3, SK.candle, v.clamp(0.0, 1.0))!,
    );
  }

  @override
  bool shouldRepaint(_FavStar o) => o.v != v;
}

/// T-50: a dhikr's meaning in the app language, under the Arabic text, with
/// the book's note (virtue + reference) when it has one. Falls back to the
/// English translation, labelled, for languages hisnmuslim.com lacks.
class _Meaning extends StatelessWidget {
  const _Meaning(this.m);
  final AdhkarMeaning m;

  @override
  Widget build(BuildContext context) {
    final dir = m.rtl ? TextDirection.rtl : TextDirection.ltr;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Directionality(
        textDirection: dir,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 40, vertical: 2),
              color: SK.text3.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 8),
            if (m.fallback)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  L10n.t('Meaning in English'),
                  textAlign: TextAlign.center,
                  style: SK.t(11, c: SK.text3),
                ),
              ),
            Text(
              m.text,
              textAlign: TextAlign.center,
              style: SK.t(14, c: SK.text2, h: 1.6),
            ),
            if (m.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                m.note,
                textAlign: TextAlign.center,
                style: SK.t(12, c: SK.text3, h: 1.5),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// T-62: what this card holds — Qur'an, hadith, dua, dhikr or a Sunnah
/// practice — as a small icon + word above the text.
class _KindBadge extends StatelessWidget {
  const _KindBadge(this.kind);
  final DhikrKind kind;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: SK.lilacSoft.withValues(alpha: kind.isQuran ? 0.55 : 0.3),
            width: 1,
          ),
          color: SK.lilac.withValues(alpha: kind.isQuran ? 0.14 : 0.06),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ico(kind.icon, size: 13, color: SK.lilacSoft),
            const SizedBox(width: 6),
            Text(
              kind.label,
              style: SK.t(11.5, c: SK.lilacSoft, w: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// T-62: a hadith reads as a quotation (a hairline on the start side), a
/// Sunnah practice as a quiet note (a dashed-looking soft panel); Qur'an,
/// dua and dhikr stay as the centred text to repeat.
class _KindFrame extends StatelessWidget {
  const _KindFrame({required this.kind, required this.child});
  final DhikrKind kind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case DhikrKind.hadith:
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            padding: const EdgeInsetsDirectional.only(start: 14, end: 4),
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(
                  color: SK.lilacSoft.withValues(alpha: 0.6),
                  width: 2,
                ),
              ),
            ),
            child: child,
          ),
        );
      case DhikrKind.guidance:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: SK.surfaceSoft,
            border: Border.all(color: SK.subtleBorder, width: 1),
          ),
          child: child,
        );
      default:
        return child;
    }
  }
}

String _refDigits(String s) => Settings.I.digits == 'latin'
    ? s
    : s.replaceAllMapped(
        RegExp('[0-9]'),
        (m) => '٠١٢٣٤٥٦٧٨٩'[m[0]!.codeUnitAt(0) - 48],
      );

/// T-52 (13): «التخريج: مسلم 4/2088» — where the dhikr is in the books of
/// hadith, as the footnotes of «حصن المسلم» give it. Quiet, small, RTL.
class _TakhrijLine extends StatelessWidget {
  const _TakhrijLine(this.ref);
  final String ref;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: 'التخريج: ',
          style: SK.t(11, c: SK.text2, w: FontWeight.w600),
        ),
        // Arabic text: Arabic-Indic digits like the rest of the screen,
        // unless the user chose Latin digits
        TextSpan(text: _refDigits(ref)),
      ],
    ),
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.start,
    style: SK.t(11, c: SK.text3, h: 1.6),
  );
}

/// T-52 (14): small «الشرح» pill under a dhikr that the book explains.
class _SharhButton extends StatelessWidget {
  const _SharhButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: L10n.tr('شرح الذكر', 'Explanation of the dhikr'),
    child: InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: SK.lilacSoft.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ico('book', size: 13, color: SK.lilacSoft),
            const SizedBox(width: 5),
            Text(
              L10n.tr('الشرح', 'Explanation'),
              style: SK.t(11.5, c: SK.lilacSoft, w: FontWeight.w600),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The explanation sheet: the dhikr, then the book's paragraphs — each
/// «قوله: ((…))» gloss shows the quoted words first — and the source.
Future<void> showSharhSheet(
  BuildContext context,
  String text,
  Sharh sharh,
) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (_) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.86,
    ),
    child: Sheet(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              L10n.tr('شرح الذكر', 'Explanation of the dhikr'),
              textAlign: TextAlign.center,
              style: SK.t(16, w: FontWeight.w600),
            ),
            if (L10n.lang != 'ar') ...[
              const SizedBox(height: 4),
              Text(
                L10n.tr('بالعربي', 'In Arabic'),
                textAlign: TextAlign.center,
                style: SK.t(11.5, c: SK.text3),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SK.surfaceSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SK.subtleBorder),
              ),
              child: Text(
                text,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: Settings.I.dhikrFont,
                  fontFamilyFallback: const [SK.naskh],
                  fontSize: 17,
                  height: 1.9,
                  color: SK.pearl,
                ),
              ),
            ),
            const SizedBox(height: 14),
            for (final p in sharh.paragraphs) ...[
              _SharhParagraph(p),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            Container(height: 1, color: SK.subtleBorder),
            const SizedBox(height: 10),
            Text(
              '${HisnSharh.book}${L10n.sep}${HisnSharh.author}\n'
              '${HisnSharh.reviewer}'
              '${sharh.page > 0 ? '${L10n.sep}ص ${arabicDigits(sharh.page)}' : ''}',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: SK.t(11, c: SK.text3, h: 1.7),
            ),
          ],
        ),
      ),
    ),
  ),
);

class _SharhParagraph extends StatelessWidget {
  const _SharhParagraph(this.p);
  final String p;

  static final _gloss = RegExp(r'^قوله:\s*(\(\(.*?\)\)\)?)\s*(.*)$');

  @override
  Widget build(BuildContext context) {
    final m = _gloss.firstMatch(p);
    final base = SK.t(14, c: SK.text2, h: 1.85);
    return Text.rich(
      m == null
          ? TextSpan(text: p)
          : TextSpan(
              children: [
                TextSpan(
                  text: '${m[1]!.replaceAll(RegExp(r'[()]'), '')}: ',
                  style: SK.t(14, c: SK.lilacSoft, w: FontWeight.w600, h: 1.85),
                ),
                TextSpan(text: m[2]),
              ],
            ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.start,
      style: base,
    );
  }
}

/// T-66: «الراوي: أبو هريرة رضي الله عنه · موقوف», then the grading exactly as
/// the book's footnote writes it: «الدرجة (حاشية حصن المسلم): حسنه الألباني …».
class _IsnadLine extends StatelessWidget {
  const _IsnadLine(this.isnad);
  final Isnad isnad;

  @override
  Widget build(BuildContext context) {
    final label = SK.t(11, c: SK.text2, w: FontWeight.w600);
    // «·» rather than «،»: narrator names carry their own commas
    // (no Arabic-Indic digits sit beside it in this line)
    final sep = TextSpan(
      text: '  ·  ',
      style: SK.t(11, c: SK.text3),
    );
    final parts = <List<InlineSpan>>[
      if (isnad.narrator != null)
        [
          TextSpan(text: '${L10n.tr('الراوي', 'Narrator')}: ', style: label),
          TextSpan(text: isnad.narrator),
        ],
      if (isnad.chain != null)
        [TextSpan(text: isnadTerm(isnad.chain!), style: label)],
    ];
    final dir = L10n.isRtl ? TextDirection.rtl : TextDirection.ltr;
    final facts = Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0) sep,
            ...parts[i],
          ],
        ],
      ),
      // T-63: the labels follow the app language; narrator & book names
      // stay as the Arabic source writes them
      textDirection: dir,
      textAlign: TextAlign.start,
      style: SK.t(11, c: SK.text3, h: 1.6),
    );
    final g = isnad.grading;
    // T-66: the footnote's words, on their own line and named as such
    Widget graded(String title, String words) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$title: ', style: label),
          TextSpan(text: '\u2067${_refDigits(words)}\u2069'),
        ],
      ),
      textDirection: dir,
      textAlign: TextAlign.start,
      style: SK.t(11, c: SK.text3, h: 1.6),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        if (parts.isNotEmpty) facts,
        if (isnad.verdict != null)
          graded(
            L10n.tr(
              'الدرجة (حاشية حصن المسلم)',
              'Grading (Hisn al-Muslim notes)',
            ),
            isnad.verdict!,
          ),
        // T-69: whose grading it is, and where it is written
        if (g != null)
          graded(
            L10n.tr('الحكم', 'Hadith grading'),
            '${g.words} (${g.grader}، ${g.book} ${g.page})',
          ),
      ],
    );
  }
}
