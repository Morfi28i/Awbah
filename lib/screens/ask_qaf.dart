import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../services/haptics.dart';
import '../services/qaf.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/mihrab_frame.dart';
import '../widgets/motion.dart';
import 'home.dart' show TabPage;
import 'more.dart' show FeaturePage;

/// T-70 «اسأل قاف»: write a question here, AWBAH copies it and opens Qaf.
/// Nothing is stored and nothing is sent from this screen.
class AskQafScreen extends StatefulWidget {
  const AskQafScreen({super.key, this.tab = false, this.initial = ''});

  /// T-71: the question from «اسأل أوبة», when it falls back to Qaf's site.
  final String initial;

  /// T-72: shown as the «اسأل أوبة» tab (no back button) until T-71 lands.
  final bool tab;
  @override
  State<AskQafScreen> createState() => _AskQafScreenState();
}

class _AskQafScreenState extends State<AskQafScreen> {
  late final _q = TextEditingController(text: widget.initial);
  final _focus = FocusNode();
  bool _busy = false;
  DateTime _last = DateTime(0);

  @override
  void dispose() {
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<(String, String)> get _ideas => [
    (
      'quran',
      L10n.tr('ما تفسير آية الكرسي؟', 'What is the tafsir of Ayat al-Kursi?'),
    ),
    (
      'sun',
      L10n.tr(
        'ما فضل أذكار الصباح والمساء؟',
        'What is the virtue of the morning and evening adhkar?',
      ),
    ),
    (
      'star',
      L10n.tr('ما هي السنن الرواتب؟', 'What are the regular sunnah prayers?'),
    ),
    (
      'search',
      L10n.tr('ما درجة هذا الحديث: ', 'How authentic is this hadith: '),
    ),
  ];

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(text, style: SK.t(13)),
        ),
      );
  }

  Future<void> _ask() async {
    // a double tap must not open two pages: opening can finish between the taps
    final now = DateTime.now();
    if (_busy || now.difference(_last).inMilliseconds < 1000) return;
    _last = now;
    Haptics.selectionClick();
    _focus.unfocus();
    setState(() => _busy = true);
    final had = _q.text.trim().isNotEmpty;
    final r = await Qaf.ask(_q.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!r.opened) {
      _say(
        r.copied
            ? L10n.tr(
                'قاف مافتحش، بس سؤالك اتنسخ. جرّب تاني أو افتح qaf.ai',
                'Qaf did not open, but your question is copied. Try again or open qaf.ai',
              )
            : L10n.tr('الرابط مارضيش يفتح', 'Could not open link'),
      );
    } else if (had) {
      _say(
        r.copied
            ? L10n.tr(
                'سؤالك اتنسخ، الصقه في خانة قاف',
                'Your question is copied, paste it into Qaf',
              )
            : L10n.tr(
                'السؤال ماتنسخش، انسخه بنفسك من الخانة',
                'The question was not copied, copy it from the box yourself',
              ),
      );
    }
  }

  /// A pushed page, or the sheet of the «اسأل أوبة» tab.
  Widget _frame({
    required String title,
    required String image,
    required Widget child,
  }) => widget.tab
      ? TabPage(
          image: image,
          sheetTop: 140,
          sheet: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                L10n.tr('اسأل أوبة', 'Ask AWBAH'),
                style: SK.t(26, w: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              child,
              const SizedBox(height: 90),
            ],
          ),
        )
      : FeaturePage(title: title, image: image, child: child);

  @override
  Widget build(BuildContext context) {
    final empty = _q.text.trim().isEmpty;
    return _frame(
      title: L10n.tr('اسأل قاف', 'Ask Qaf'),
      image: 'assets/bg/isha.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MotionReveal(
            index: 0,
            child: Text(
              L10n.tr(
                'مساعد ذكي بيدوّر في آلاف كتب التراث الإسلامي، ويجيبلك الإجابة ومعاها الكتاب والصفحة.',
                'An AI assistant that searches thousands of classical Islamic books and answers with the book and page.',
              ),
              style: SK.t(14.5, c: SK.text2, h: 1.7),
            ),
          ),
          const SizedBox(height: 16),
          MotionReveal(
            index: 1,
            child: Glass(
              radius: 22,
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('qaf-question'),
                      controller: _q,
                      focusNode: _focus,
                      onChanged: (_) => setState(() {}),
                      minLines: 3,
                      maxLines: 7,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(Qaf.maxQuestion),
                      ],
                      style: SK.t(16, c: SK.pearl, h: 1.6),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: L10n.tr(
                          'اكتب سؤالك هنا',
                          'Write your question here',
                        ),
                        hintStyle: SK.t(15, c: SK.text3),
                      ),
                    ),
                  ),
                  if (_q.text.isNotEmpty)
                    IconButton(
                      tooltip: L10n.tr('امسح السؤال', 'Clear question'),
                      onPressed: () => setState(_q.clear),
                      icon: Ico('close', size: 16, color: SK.text3),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          MotionReveal(
            index: 2,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final (icon, text) in _ideas) _idea(icon, text)],
            ),
          ),
          const SizedBox(height: 20),
          MotionReveal(
            index: 3,
            child: PearlButton(
              empty
                  ? L10n.tr('افتح قاف', 'Open Qaf')
                  : L10n.tr('انسخ السؤال وافتح قاف', 'Copy and open Qaf'),
              onTap: _busy ? null : _ask,
            ),
          ),
          const SizedBox(height: 20),
          MotionReveal(
            index: 4,
            child: Glass(
              radius: 22,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _note(
                    'info',
                    L10n.tr(
                      'الإجابة من ذكاء اصطناعي وممكن تغلط، ومش فتوى. افتح المصدر واتأكد، واسأل شيخ في اللي يخص دينك.',
                      'The answer comes from AI and can be wrong. It is not a fatwa. Open the source to check, and ask a scholar about your own case.',
                    ),
                  ),
                  _note(
                    'lock',
                    L10n.tr(
                      'أوبة مش بتحفظ سؤالك ولا بتبعته. لما تلصقه في قاف بيوصل لهم هم، فبلاش تكتب بيانات شخصية.',
                      'AWBAH does not save or send your question. Once you paste it into Qaf it goes to them, so leave out personal details.',
                    ),
                  ),
                  _note(
                    'user',
                    L10n.tr(
                      'قاف خدمة مستقلة عن أوبة. تقدر تسأل كام سؤال من غير حساب، وبعدها ممكن يطلب منك تسجّل.',
                      'Qaf is independent of AWBAH. You can ask a few questions without an account, then it may ask you to sign in.',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          MotionReveal(index: 5, child: const QafCredits()),
        ],
      ),
    );
  }

  Widget _idea(String icon, String text) => PressScale(
    onTap: () {
      Haptics.selectionClick();
      setState(() {
        _q.text = text;
        _q.selection = TextSelection.collapsed(offset: text.length);
      });
      // an unfinished idea («this hadith: ») waits for the person's own words
      if (text.endsWith(' ')) _focus.requestFocus();
    },
    child: Glass(
      radius: 999,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Ico(icon, size: 14, color: SK.candle),
          const SizedBox(width: 8),
          Flexible(
            child: Text(text.trim(), style: SK.t(12.5, c: SK.text2)),
          ),
        ],
      ),
    ),
  );

  Widget _note(String icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Ico(icon, size: 16, color: SK.lilacSoft),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: SK.t(13, c: SK.text2, h: 1.65)),
        ),
      ],
    ),
  );
}

/// Who made Qaf, on AWBAH's thread-and-diamond rail, then whose rights
/// (T-70; shared by «اسأل قاف» and «اسأل أوبة» T-71).
class QafCredits extends StatelessWidget {
  const QafCredits({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        L10n.tr('اللي ورا قاف', 'The people behind Qaf'),
        style: SK.t(17, w: FontWeight.w600),
      ),
      const SizedBox(height: 12),
      Stack(
        children: [
          PositionedDirectional(
            start: 10.25,
            top: 12,
            bottom: 12,
            child: Container(
              width: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    SK.lilac.withValues(alpha: 0.05),
                    SK.lilac.withValues(alpha: 0.45),
                    SK.lilac.withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
          ),
          Column(
            children: [
              for (final (name, work) in Qaf.team)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 22,
                        height: 22,
                        child: Center(
                          child: Transform.rotate(
                            angle: 0.785398,
                            child: Container(
                              width: 9,
                              height: 9,
                              color: SK.candle,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: SK.t(14.5, w: FontWeight.w500)),
                            Text(work, style: SK.t(12.5, c: SK.text2, h: 1.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 2),
      Text(Qaf.rights, style: SK.t(12.5, c: SK.text2, h: 1.7)),
      const SizedBox(height: 4),
      Wrap(
        spacing: 4,
        children: [
          _textLink(context, L10n.tr('فريق قاف', 'Qaf team'), Qaf.about),
          _textLink(context, L10n.tr('شروط قاف', 'Qaf terms'), Qaf.terms),
          _textLink(context, L10n.tr('خصوصية قاف', 'Qaf privacy'), Qaf.privacy),
        ],
      ),
    ],
  );

  Widget _textLink(BuildContext context, String label, Uri uri) => TextButton(
    onPressed: () async {
      if (!await Qaf.open(uri) && context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: SK.plum,
              content: Text(
                L10n.tr('الرابط مارضيش يفتح', 'Could not open link'),
                style: SK.t(13),
              ),
            ),
          );
      }
    },
    child: Text(label, style: SK.t(12.5, c: SK.lilac)),
  );
}

/// The section on the More tab.
class QafCard extends StatelessWidget {
  const QafCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: PressScale(
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: Glass(
        radius: 22,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 16, 12),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              height: 56,
              child: CustomPaint(
                painter: const MihrabPainter(rise: 18),
                child: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Center(
                    child: Ico('search', size: 18, color: SK.candle),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    L10n.tr('اسأل قاف', 'Ask Qaf'),
                    style: SK.t(16, w: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    L10n.tr(
                      'مساعد ذكي بيجاوب من كتب التراث بالمصدر',
                      'An AI assistant that answers from classical books',
                    ),
                    style: SK.t(12, c: SK.text2, h: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Ico('fwd', size: 14, color: SK.text3),
          ],
        ),
      ),
    ),
  );
}
