import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart' show uiDigits;
import '../services/ask_awbah.dart';
import '../services/haptics.dart';
import '../services/qaf.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import 'ask_qaf.dart';
import 'home.dart' show TabPage;

/// T-71 «اسأل أوبة»: the question is answered inside AWBAH from classical
/// books (Qaf's library), with every passage it rests on under the answer.
///
/// States: empty (ideas) · loading · answer · not found · error. The first
/// question waits for consent because it leaves the phone.
class AskAwbahScreen extends StatefulWidget {
  const AskAwbahScreen({super.key});
  @override
  State<AskAwbahScreen> createState() => _AskAwbahScreenState();
}

enum _Phase { idle, loading, answer, notFound, error }

class _AskAwbahScreenState extends State<AskAwbahScreen> {
  final _q = TextEditingController();
  final _focus = FocusNode();
  final _sourceKeys = <int, GlobalKey>{};
  _Phase _phase = _Phase.idle;
  AskError? _error;
  String _asked = '';
  String _answer = '';
  List<AskSource> _sources = const [];
  List<AskTurn> _history = const [];
  bool? _consent;
  int? _open;
  DateTime _last = DateTime(0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await AskAwbah.hasConsent();
    final h = await AskAwbah.history();
    if (mounted) {
      setState(() {
        _consent = c;
        _history = h;
      });
    }
  }

  @override
  void dispose() {
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<(String, String)> get _ideas => [
    (
      'star',
      L10n.tr(
        'ما فضل صلاة الفجر في جماعة؟',
        'What is the virtue of praying Fajr in congregation?',
      ),
    ),
    ('moon', L10n.tr('هل الوتر واجب أم سنة؟', 'Is witr obligatory or sunnah?')),
    (
      'quran',
      L10n.tr(
        'ما معنى «إياك نعبد وإياك نستعين»؟',
        'What does «You alone we worship» mean?',
      ),
    ),
    ('hands', L10n.tr('ما آداب الدعاء؟', 'What are the manners of du’a?')),
  ];

  Future<void> _ask() async {
    final now = DateTime.now();
    final q = _q.text.trim();
    if (_phase == _Phase.loading ||
        now.difference(_last).inMilliseconds < 1200) {
      return;
    }
    if (q.length < AskAwbah.minQuestion) {
      setState(() {
        _phase = _Phase.error;
        _error = AskError.short;
      });
      return;
    }
    _last = now;
    Haptics.selectionClick();
    _focus.unfocus();
    setState(() {
      _phase = _Phase.loading;
      _asked = q;
      _open = null;
    });
    final r = await AskAwbah.ask(q);
    _last = DateTime(0); // the guard is for double taps while asking
    if (!mounted) return;
    if (r.found) {
      final turn = AskTurn(q, r.answer, r.sources, DateTime.now());
      await AskAwbah.remember(turn);
      if (!mounted) return;
      Haptics.lightImpact();
      setState(() {
        _phase = _Phase.answer;
        _answer = r.answer;
        _sources = r.sources;
        _history = [turn, ..._history].take(AskAwbah.historyMax).toList();
      });
    } else {
      setState(() {
        _phase = r.error == null ? _Phase.notFound : _Phase.error;
        _error = r.error;
      });
    }
  }

  void _show(AskTurn t) {
    Haptics.selectionClick();
    setState(() {
      _phase = _Phase.answer;
      _asked = t.question;
      _answer = t.answer;
      _sources = t.sources;
      _open = null;
    });
  }

  Future<void> _forget() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: SK.plum,
        title: Text(
          L10n.tr('تمسح أسئلتك؟', 'Clear your questions?'),
          style: SK.t(17, w: FontWeight.w600),
        ),
        content: Text(
          L10n.tr(
            'هتتمسح من الجهاز ده ومش هترجع.',
            'They will be removed from this device for good.',
          ),
          style: SK.t(14, c: SK.text2, h: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(L10n.tr('لأ', 'No'), style: SK.t(14, c: SK.text2)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(
              L10n.tr('امسح', 'Clear'),
              style: SK.t(14, c: SK.candle),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AskAwbah.forget();
    if (mounted) setState(() => _history = const []);
  }

  void _toQaf() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => AskQafScreen(initial: _asked.isEmpty ? _q.text : _asked),
    ),
  );

  void _jump(int n) {
    Haptics.selectionClick();
    setState(() => _open = n);
    final c = _sourceKeys[n]?.currentContext;
    if (c != null) {
      Scrollable.ensureVisible(
        c,
        duration: const Duration(milliseconds: 350),
        alignment: 0.2,
      );
    }
  }

  @override
  Widget build(BuildContext context) => TabPage(
    image: 'assets/bg/isha.jpg',
    sheetTop: 140,
    sheet: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          L10n.tr('اسأل أوبة', 'Ask AWBAH'),
          style: SK.t(26, w: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          L10n.tr(
            'اسأل عن دينك، والإجابة من كتب التراث ومعاها الكتاب والصفحة.',
            'Ask about your faith; the answer comes from classical books, with the book and page.',
          ),
          style: SK.t(14, c: SK.text2, h: 1.65),
        ),
        const SizedBox(height: 14),
        if (!AskAwbah.available)
          _offCard()
        else if (_consent == null)
          const SizedBox(height: 120)
        else if (_consent == false)
          _consentCard()
        else ...[
          _input(),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: KeyedSubtree(key: ValueKey(_phase), child: _body()),
          ),
        ],
        if (!Qaf.onHold) ...[const SizedBox(height: 22), _notes()],
        if (_history.isNotEmpty && AskAwbah.available && _consent == true) ...[
          const SizedBox(height: 22),
          _historyList(),
        ],
        if (!Qaf.onHold) ...[const SizedBox(height: 26), const QafCredits()],
        // on hold the card is alone: let the sheet reach the bottom
        if (Qaf.onHold)
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.42),
        const SizedBox(height: 90),
      ],
    ),
  );

  Widget _offCard() => Glass(
    radius: 22,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Ico('alarm', size: 18, color: SK.candle),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                L10n.tr('تحت الإنشاء', 'Under construction'),
                style: SK.t(16, w: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          L10n.tr(
            'المساعد اللي بيجاوب من كتب التراث لسه بيتبني، وهيوصلك في تحديث جاي إن شاء الله.',
            'The assistant that answers from heritage books is still being built and will reach you in a coming update, God willing.',
          ),
          style: SK.t(13.5, c: SK.text2, h: 1.65),
        ),
        if (!Qaf.onHold) ...[
          const SizedBox(height: 14),
          PearlButton(
            L10n.tr('اسأل في موقع قاف', 'Ask on Qaf’s site'),
            onTap: _toQaf,
          ),
        ],
      ],
    ),
  );

  Widget _consentCard() => Glass(
    key: const ValueKey('ask-consent'),
    radius: 22,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          L10n.tr('قبل أول سؤال', 'Before your first question'),
          style: SK.t(17, w: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        _note(
          'cloud',
          L10n.tr(
            'سؤالك هيطلع من موبايلك لسيرفر أوبة، ومنه لمكتبة قاف عشان تدوّر في الكتب، ولموديل ذكاء اصطناعي على Cloudflare عشان يكتب الإجابة.',
            'Your question leaves your phone for AWBAH’s server, then Qaf’s library to search the books, and an AI model on Cloudflare to write the answer.',
          ),
        ),
        _note(
          'lock',
          L10n.tr(
            'أوبة مش بتحفظ سؤالك على السيرفر ولا بتربطه بيك. أسئلتك اللي فاتت بتفضل على جهازك بس، وتقدر تمسحها.',
            'AWBAH does not keep your question on the server or tie it to you. Past questions stay on your device only, and you can clear them.',
          ),
        ),
        _note(
          'info',
          L10n.tr(
            'بلاش تكتب اسمك أو بيانات شخصية في السؤال.',
            'Leave your name and personal details out of the question.',
          ),
        ),
        const SizedBox(height: 6),
        PearlButton(
          L10n.tr('موافق، ابدأ', 'Agree and start'),
          onTap: () async {
            Haptics.selectionClick();
            await AskAwbah.setConsent(true);
            if (mounted) setState(() => _consent = true);
          },
        ),
      ],
    ),
  );

  Widget _input() {
    final loading = _phase == _Phase.loading;
    return Glass(
      radius: 22,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('ask-question'),
              controller: _q,
              focusNode: _focus,
              enabled: !loading,
              onChanged: (_) => setState(() {}),
              minLines: 2,
              maxLines: 6,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _ask(),
              inputFormatters: [
                LengthLimitingTextInputFormatter(AskAwbah.maxQuestion),
              ],
              style: SK.t(16, c: SK.pearl, h: 1.6),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: L10n.tr('اكتب سؤالك هنا', 'Write your question here'),
                hintStyle: SK.t(15, c: SK.text3),
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('ask-send'),
            tooltip: L10n.tr('اسأل', 'Ask'),
            onPressed: loading || _q.text.trim().isEmpty ? null : _ask,
            icon: Ico(
              'fwd',
              size: 20,
              color: _q.text.trim().isEmpty ? SK.text3 : SK.candle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() => switch (_phase) {
    _Phase.idle => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final (icon, text) in _ideas) _idea(icon, text)],
    ),
    _Phase.loading => _loading(),
    _Phase.answer => _answerCard(),
    _Phase.notFound => _message(
      'search',
      L10n.tr('ملقيتش إجابة واضحة في الكتب', 'No clear answer in the books'),
      L10n.tr(
        'جرّب تكتب السؤال بكلمات تانية أو أوضح، أو اسأل في موقع قاف نفسه.',
        'Try other or clearer words, or ask on Qaf’s own site.',
      ),
      retry: false,
    ),
    _Phase.error => _errorCard(),
  };

  Widget _loading() => Glass(
    key: const ValueKey('ask-loading'),
    radius: 22,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_asked, style: SK.t(14.5, c: SK.text2, h: 1.6)),
        const SizedBox(height: 14),
        Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: SK.candle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                L10n.tr(
                  'بندوّر في الكتب ونكتب الإجابة…',
                  'Searching the books and writing the answer…',
                ),
                style: SK.t(14, c: SK.pearl),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _errorCard() {
    final (title, body) = switch (_error) {
      AskError.short => (
        L10n.tr('السؤال قصير', 'The question is too short'),
        L10n.tr(
          'اكتب سؤالك كامل عشان ندوّر عليه.',
          'Write your full question so we can search for it.',
        ),
      ),
      AskError.long => (
        L10n.tr('السؤال طويل', 'The question is too long'),
        L10n.tr('اختصره لحد ٥٠٠ حرف.', 'Keep it under 500 characters.'),
      ),
      AskError.offline => (
        L10n.tr('مفيش اتصال', 'No connection'),
        L10n.tr(
          'اتأكد من النت وجرّب تاني.',
          'Check your internet and try again.',
        ),
      ),
      AskError.limit => (
        L10n.tr('خلصت أسئلة النهارده', 'That’s today’s questions'),
        L10n.tr(
          'تقدر تسأل تاني بكرة، أو اسأل في موقع قاف دلوقتي.',
          'You can ask again tomorrow, or ask on Qaf’s site now.',
        ),
      ),
      AskError.busy => (
        L10n.tr('المساعد عليه ضغط', 'The assistant is busy'),
        L10n.tr(
          'جرّب كمان شوية، أو اسأل في موقع قاف دلوقتي.',
          'Try a little later, or ask on Qaf’s site now.',
        ),
      ),
      _ => (
        L10n.tr('حصلت مشكلة', 'Something went wrong'),
        L10n.tr('جرّب تاني كمان شوية.', 'Try again in a little while.'),
      ),
    };
    final retry =
        _error == AskError.offline ||
        _error == AskError.server ||
        _error == AskError.busy;
    return _message('info', title, body, retry: retry);
  }

  Widget _message(
    String icon,
    String title,
    String body, {
    required bool retry,
  }) => Glass(
    key: ValueKey('ask-$title'),
    radius: 22,
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Ico(icon, size: 18, color: SK.candle),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title, style: SK.t(16, w: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(body, style: SK.t(13.5, c: SK.text2, h: 1.65)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          children: [
            if (retry)
              TextButton(
                onPressed: _ask,
                child: Text(
                  L10n.tr('جرّب تاني', 'Try again'),
                  style: SK.t(13.5, c: SK.candle, w: FontWeight.w600),
                ),
              ),
            TextButton(
              onPressed: _toQaf,
              child: Text(
                L10n.tr('اسأل في موقع قاف', 'Ask on Qaf’s site'),
                style: SK.t(13.5, c: SK.lilac),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  /// «… [2]» → the number is a tappable link to source 2 below.
  List<InlineSpan> _spans(String text) {
    final out = <InlineSpan>[];
    final re = RegExp(r'\[([0-9،, ]+)\]');
    var at = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > at) out.add(TextSpan(text: text.substring(at, m.start)));
      final nums = m
          .group(1)!
          .split(RegExp(r'[،, ]+'))
          .where((e) => e.isNotEmpty)
          .map(int.parse);
      for (final n in nums) {
        if (!_sources.any((s) => s.n == n)) continue;
        out.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Semantics(
              button: true,
              label: L10n.tr('المصدر $n', 'Source $n'),
              child: GestureDetector(
                onTap: () => _jump(n),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: SK.candle.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: SK.candle.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    uiDigits(n),
                    style: SK.t(11.5, c: SK.candle, w: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      at = m.end;
    }
    if (at < text.length) out.add(TextSpan(text: text.substring(at)));
    return out;
  }

  Widget _answerCard() => Column(
    key: const ValueKey('ask-answer'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Glass(
        radius: 22,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_asked, style: SK.t(13.5, c: SK.text3, h: 1.55)),
            const SizedBox(height: 10),
            SelectableText.rich(
              TextSpan(
                style: SK.t(16, c: SK.pearl, h: 1.85),
                children: _spans(_answer),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Ico('info', size: 13, color: SK.text3),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    L10n.tr(
                      'إجابة آلية من المصادر تحت، مش فتوى. افتح المصدر واتأكد.',
                      'An automatic answer from the sources below, not a fatwa. Open the source to check.',
                    ),
                    style: SK.t(12, c: SK.text3, h: 1.5),
                  ),
                ),
                IconButton(
                  tooltip: L10n.tr('انسخ الإجابة', 'Copy the answer'),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(
                        text:
                            '$_asked\n\n$_answer\n\n${_sources.map((s) => '[${s.n}] ${s.title} ${s.url ?? ''}').join('\n')}',
                      ),
                    );
                    Haptics.selectionClick();
                  },
                  icon: Ico('share', size: 16, color: SK.text2),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Text(L10n.tr('المصادر', 'Sources'), style: SK.t(16, w: FontWeight.w600)),
      const SizedBox(height: 8),
      for (final s in _sources) _source(s),
    ],
  );

  Widget _source(AskSource s) {
    final key = _sourceKeys.putIfAbsent(s.n, GlobalKey.new);
    final open = _open == s.n;
    final line = [
      if (s.book.isNotEmpty) s.book,
      if (s.author.isNotEmpty) s.author,
      if (s.where.isNotEmpty) L10n.tr('ج/ص ${s.where}', 'vol/p ${s.where}'),
    ].join(L10n.tr('، ', ', '));
    return Padding(
      key: key,
      padding: const EdgeInsets.only(bottom: 10),
      child: PressScale(
        scale: 0.99,
        onTap: () => setState(() => _open = open ? null : s.n),
        child: Glass(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SK.candle.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Text(
                      uiDigits(s.n),
                      style: SK.t(11.5, c: SK.candle, w: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      line.isEmpty ? s.title : line,
                      style: SK.t(13.5, w: FontWeight.w600, h: 1.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                alignment: Alignment.topCenter,
                child: Text(
                  s.text,
                  maxLines: open ? null : 3,
                  overflow: open ? TextOverflow.visible : TextOverflow.ellipsis,
                  style: SK.t(14, c: SK.text2, h: 1.8),
                ),
              ),
              Wrap(
                spacing: 2,
                children: [
                  if (s.url != null)
                    TextButton(
                      onPressed: () => Qaf.open(s.url!),
                      child: Text(
                        L10n.tr('افتح في قاف', 'Open in Qaf'),
                        style: SK.t(12.5, c: SK.lilac),
                      ),
                    ),
                  if (s.turathUrl != null)
                    TextButton(
                      onPressed: () => Qaf.open(s.turathUrl!),
                      child: Text(
                        L10n.tr('الصفحة المطبوعة', 'Printed page'),
                        style: SK.t(12.5, c: SK.lilac),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _historyList() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              L10n.tr('أسئلتك اللي فاتت', 'Your past questions'),
              style: SK.t(16, w: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: _forget,
            child: Text(
              L10n.tr('امسحها', 'Clear'),
              style: SK.t(12.5, c: SK.text2),
            ),
          ),
        ],
      ),
      for (final t in _history.take(8))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PressScale(
            scale: 0.99,
            onTap: () => _show(t),
            child: Glass(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Ico('alarm', size: 14, color: SK.text3),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t.question,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SK.t(13.5, c: SK.text2, h: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );

  Widget _notes() => Glass(
    radius: 22,
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Column(
      children: [
        _note(
          'info',
          L10n.tr(
            'الإجابة من ذكاء اصطناعي وممكن تغلط، ومش فتوى. اسأل شيخ في اللي يخص حالتك.',
            'The answer comes from AI and can be wrong. It is not a fatwa; ask a scholar about your own case.',
          ),
        ),
        _note(
          'book',
          L10n.tr(
            'المصادر من مكتبة قاف (qaf.ai)، والكتب من المكتبة الشاملة عن طريق Turath.io.',
            'Sources come from Qaf’s library (qaf.ai); the books come from the Shamela library through Turath.io.',
          ),
        ),
      ],
    ),
  );

  Widget _idea(String icon, String text) => PressScale(
    onTap: () {
      Haptics.selectionClick();
      setState(() {
        _q.text = text;
        _q.selection = TextSelection.collapsed(offset: text.length);
      });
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
            child: Text(text, style: SK.t(12.5, c: SK.text2)),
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
