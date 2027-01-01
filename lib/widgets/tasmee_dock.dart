// T-51: the small floating Tasmee bar at the bottom of the reader.

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/l10n.dart';
import '../data/quran.dart';
import '../services/haptics.dart';
import '../services/tasmee/tajweed/tajweed_pack.dart';
import '../services/tasmee/tasmee_live.dart';
import '../services/tasmee/tasmee_session.dart';
import '../services/tasmee/tasmee_text.dart';
import '../theme.dart';
import 'ico.dart';
import 'motion.dart';
import 'tasmee_history.dart';
import 'tasmee_review.dart';
import '../screens/quran_screens.dart' show openReview;

class TasmeeDock extends StatefulWidget {
  const TasmeeDock({super.key});
  @override
  State<TasmeeDock> createState() => _TasmeeDockState();
}

class _TasmeeDockState extends State<TasmeeDock> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // the microphone is let go as soon as the app leaves the screen
    if (state != AppLifecycleState.resumed) TasmeeLive.I.session?.stop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: TasmeeLive.I,
    builder: (context, _) {
      final s = TasmeeLive.I.session;
      final r = TasmeeLive.I.result;
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.4),
              end: Offset.zero,
            ).animate(a),
            child: c,
          ),
        ),
        child: s == null && r == null
            ? const SizedBox.shrink(key: ValueKey('off'))
            : Padding(
                key: ValueKey(s == null ? 'result' : 'on'),
                padding: EdgeInsets.fromLTRB(
                  12,
                  0,
                  12,
                  MediaQuery.paddingOf(context).bottom + 12,
                ),
                child: Glass(
                  radius: 24,
                  blur: 20,
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: s != null ? _running(s) : _result(r!),
                  ),
                ),
              ),
      );
    },
  );

  (int, int) _counts(TasmeeSession s) {
    final p = s.progress;
    var shown = 0, total = 0;
    for (var i = 0; i < s.words.length; i++) {
      if (!s.words[i].spoken) continue;
      total++;
      if (p.shows(i)) shown++;
    }
    return (shown, total);
  }

  /// Before the first Tasmee ever: one tap fetches the model, inside the app.
  Widget _pack(TasmeeSession s) {
    final got = s.getting;
    final broken = s.block == TasmeeBlock.broken;
    final mb = TajweedModel.megabytes;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                broken
                    ? L10n.tr(
                        'محرك أوبة مش قادر يشتغل على الجهاز ده',
                        'AWBAH’s engine can’t run on this device',
                      )
                    : L10n.tr(
                        'التسميع جوه أوبة، من غير أي إعدادات',
                        'Tasmee inside AWBAH, nothing to set up',
                      ),
                style: SK.t(14, w: FontWeight.w700, c: SK.candle),
              ),
            ),
            const SizedBox(width: 8),
            _small(
              'close',
              L10n.tr('إنهاء التسميع', 'End Tasmee'),
              TasmeeLive.I.end,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(switch (s.packError) {
          TajweedPackError.network => L10n.tr(
            'التنزيل ماكملش. اتأكد من النت وجرّب تاني.',
            'The download didn’t finish. Check your connection and try again.',
          ),
          TajweedPackError.corrupt => L10n.tr(
            'الملف نزل ناقص فاتمسح. جرّب تاني.',
            'The file arrived incomplete and was removed. Try again.',
          ),
          TajweedPackError.storage => L10n.tr(
            'مفيش مساحة كفاية على الجهاز.',
            'Not enough storage on this device.',
          ),
          null when broken => L10n.tr(
            'تقدر تكمّل بمحرك الكلام بتاع التليفون.',
            'You can go on with the phone’s own speech recognizer.',
          ),
          null => L10n.tr(
            'تنزيل مرة واحدة (${arabicDigits(mb)} ميجا)، وبعدها يشتغل من غير نت. صوتك بيفضل على جهازك.',
            'One download ($mb MB), then it works offline. Your voice stays on your device.',
          ),
        }, style: SK.t(12, c: SK.text2, h: 1.5)),
        const SizedBox(height: 10),
        if (got != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: got == 0 ? null : got,
              minHeight: 4,
              backgroundColor: SK.track,
              valueColor: AlwaysStoppedAnimation(SK.candle),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            L10n.tr(
              'بينزّل… ${arabicDigits((got * 100).round())}٪',
              'Downloading… ${(got * 100).round()}%',
            ),
            textAlign: TextAlign.center,
            style: SK.t(11, c: SK.text2),
          ),
        ] else
          _action(
            broken ? 'mic' : 'download',
            broken
                ? L10n.tr('كمّل بمحرك التليفون', 'Use the phone’s recognizer')
                : L10n.tr('نزّل وابدأ التسميع', 'Download and start'),
            broken ? s.usePhone : s.getPack,
            strong: true,
          ),
      ],
    );
  }

  Widget _running(TasmeeSession s) {
    if (s.getting != null ||
        s.block == TasmeeBlock.pack ||
        s.block == TasmeeBlock.broken) {
      return _pack(s);
    }
    final (shown, total) = _counts(s);
    final blocked = s.block == TasmeeBlock.permission;
    return Row(
      children: [
        _small(
          'close',
          L10n.tr('إنهاء التسميع', 'End Tasmee'),
          TasmeeLive.I.end,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _status(s),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SK.t(
                  12.5,
                  w: FontWeight.w600,
                  c: s.block != TasmeeBlock.none ? SK.danger : SK.candle,
                  h: 1.3,
                ),
              ),
              if (blocked)
                Semantics(
                  button: true,
                  child: GestureDetector(
                    onTap: openAppSettings,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        L10n.tr('افتح الإعدادات', 'Open settings'),
                        style: SK.t(12, c: SK.pearl, w: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : shown / total,
                  minHeight: 3,
                  backgroundColor: SK.track,
                  valueColor: AlwaysStoppedAnimation(SK.candle),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  // the whole count, shrunk to fit beside the two pills
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        L10n.tr(
                          '${arabicDigits(shown)} من ${arabicDigits(total)} كلمة',
                          '$shown of $total words',
                        ),
                        maxLines: 1,
                        style: SK.t(10.5, c: SK.text2),
                      ),
                    ),
                  ),
                  _toggle(
                    L10n.tr('أول كلمة', 'First word'),
                    TasmeeLive.I.firstWords,
                    TasmeeLive.I.toggleFirstWords,
                  ),
                  const SizedBox(width: 6),
                  _toggle(
                    L10n.tr('السجل', 'History'),
                    false,
                    () => showTasmeeHistory(context),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _small('bulb', L10n.tr('لمحة', 'Peek'), s.hint),
        const SizedBox(width: 8),
        _mic(s),
      ],
    );
  }

  String _status(TasmeeSession s) {
    final p = s.progress;
    switch (s.block) {
      case TasmeeBlock.permission:
        return L10n.tr(
          'محتاجين إذن الميكروفون عشان نسمعك.',
          'Microphone access is needed to hear you.',
        );
      case TasmeeBlock.unavailable:
        return L10n.tr(
          'التعرّف على الكلام مش متاح على الجهاز ده.',
          'Speech recognition isn\'t available on this device.',
        );
      case TasmeeBlock.noArabic:
        return L10n.tr(
          'فعّل اللغة العربية في التعرّف على الكلام من إعدادات الجهاز.',
          'Add Arabic to speech recognition in your device settings.',
        );
      case TasmeeBlock.none || TasmeeBlock.pack || TasmeeBlock.broken:
    }
    if (s.starting) return L10n.tr('ثانية…', 'One moment…');
    if (s.letterAt != null &&
        s.letterAt == p.revealed &&
        p.revealed < s.words.length) {
      final next = plainLetters(s.words[p.revealed].display);
      final c = next.isEmpty ? '' : next[0];
      return L10n.tr(
        'الكلمة الجاية بتبدأ بحرف «$c» — «لمحة» تاني تشوفها',
        'The next word starts with «$c» — peek again to see it',
      );
    }
    if (!s.listening) {
      return L10n.tr('متوقف — اضغط لتكمل.', 'Paused — tap to go on.');
    }
    if (p.strayRun >= 2 && p.revealed < s.words.length) {
      final next = plainLetters(s.words[p.revealed].display);
      final c = next.isEmpty ? '' : next[0];
      return L10n.tr(
        'راجع حفظك… الكلمة الجاية بتبدأ بحرف «$c»',
        'Check your memory… the next word starts with «$c»',
      );
    }
    return L10n.tr('بسمعك…', 'Listening…');
  }

  /// A small text pill under the progress: an option or a link.
  Widget _toggle(String label, bool on, VoidCallback onTap) => Semantics(
    toggled: on,
    label: label,
    child: PressScale(
      scale: 0.94,
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: on ? SK.candle.withValues(alpha: 0.22) : SK.surfaceSoft,
            border: Border.all(
              color: on ? SK.candle.withValues(alpha: 0.6) : SK.glassBorder,
            ),
          ),
          child: Text(
            label,
            style: SK.t(10, w: FontWeight.w600, c: on ? SK.candle : SK.text2),
          ),
        ),
      ),
    ),
  );

  Widget _small(String icon, String tip, VoidCallback onTap) => Tooltip(
    message: tip,
    child: Semantics(
      label: tip,
      child: PressScale(
        scale: 0.92,
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: SK.surfaceSoft,
            border: Border.all(color: SK.glassBorder),
          ),
          child: Center(child: Ico(icon, size: 17)),
        ),
      ),
    ),
  );

  Widget _mic(TasmeeSession s) {
    final on = s.listening;
    final level = on ? s.engine.level : 0.0;
    return Semantics(
      label: on
          ? L10n.tr('إيقاف التسميع', 'Stop Tasmee')
          : L10n.tr('بدء التسميع', 'Start Tasmee'),
      child: PressScale(
        scale: 0.93,
        onTap: () => on ? s.stop() : s.start(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? SK.candle : SK.surfaceSoft,
            border: Border.all(color: on ? SK.candle : SK.glassBorder),
            boxShadow: [
              if (on)
                BoxShadow(
                  color: SK.candle.withValues(alpha: 0.25 + 0.35 * level),
                  blurRadius: 12 + 20 * level,
                  spreadRadius: 1 + 6 * level,
                ),
            ],
          ),
          child: Center(
            child: s.starting
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SK.candle,
                    ),
                  )
                : Ico(
                    on ? 'pause' : 'mic',
                    size: 22,
                    color: on ? SK.bg : SK.pearl,
                  ),
          ),
        ),
      ),
    );
  }

  static String _clock(Duration d) {
    final m = d.inMinutes, sec = d.inSeconds % 60;
    final t = '$m:${sec.toString().padLeft(2, '0')}';
    if (L10n.isEn) return t;
    const east = '٠١٢٣٤٥٦٧٨٩';
    return t.replaceAllMapped(
      RegExp('[0-9]'),
      (x) => east[x[0]!.codeUnitAt(0) - 48],
    );
  }

  String _n(int n) => L10n.isEn ? '$n' : arabicDigits(n);

  /// The summary a run leaves: how it went, against last time, what to review.
  Widget _result(TasmeeResult r) {
    final clean = r.mistakes == 0 && r.hinted.isEmpty;
    final title = r.complete && clean
        ? L10n.tr('ما شاء الله، تمّ التسميع', 'Masha\'Allah — Tasmee complete')
        : L10n.tr('نتيجة التسميع', 'Tasmee result');
    final stats = [
      L10n.tr('دقة ${_n(r.accuracy)}٪', '${r.accuracy}% accuracy'),
      L10n.tr('${_n(r.mistakes)} غلطة', '${r.mistakes} mistakes'),
      if (r.hinted.isNotEmpty)
        L10n.tr('${_n(r.hinted.length)} لمحة', '${r.hinted.length} peeks'),
      _clock(r.took),
    ].join(L10n.sep);
    final b = r.before;
    final compare = b == null
        ? null
        : b > r.mistakes
        ? L10n.tr(
            'أحسن من آخر مرة (كانت ${_n(b)} غلطة)',
            'Better than last time ($b mistakes then)',
          )
        : b == r.mistakes
        ? L10n.tr('زي آخر مرة', 'Same as last time')
        : L10n.tr(
            'آخر مرة كانت ${_n(b)} بس — راجعها',
            'Last time had only $b — review it',
          );
    final ayat = r.weak.map(_n).join('، ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: SK.t(14.5, w: FontWeight.w700, c: SK.candle),
              ),
            ),
            _toggle(
              L10n.tr('السجل', 'History'),
              false,
              () => showTasmeeHistory(context),
            ),
            const SizedBox(width: 8),
            _small('close', L10n.tr('إغلاق', 'Close'), TasmeeLive.I.dismiss),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          stats,
          style: SK.t(12.5, c: SK.pearl, w: FontWeight.w600),
        ),
        if (compare != null) ...[
          const SizedBox(height: 2),
          Text(compare, style: SK.t(11.5, c: SK.text2)),
        ],
        if (r.weak.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            L10n.tr('آيات محتاجة مراجعة: $ayat', 'Ayat to review: $ayat'),
            style: SK.t(11.5, c: SK.text2),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            if (r.mistakeAyat.isNotEmpty) ...[
              Expanded(
                child: _action(
                  'mic',
                  L10n.tr('سمّع غلطاتك', 'Recite your mistakes'),
                  TasmeeLive.I.reciteMistakes,
                  strong: true,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: _action(
                'loop',
                L10n.tr('سمّع تاني', 'Again'),
                TasmeeLive.I.again,
                strong: r.mistakeAyat.isEmpty && r.next == null,
              ),
            ),
          ],
        ),
        // T-79: the review goes on with the next ayat due today
        if (r.next case final next?) ...[
          const SizedBox(height: 8),
          FutureBuilder<List<Surah>>(
            future: Quran.load(),
            builder: (_, snap) => snap.hasData
                ? _action(
                    'fwd',
                    L10n.tr(
                      'كمّل المراجعة: ${reviewName(next, snap.data!)}',
                      'Continue: ${reviewName(next, snap.data!)}',
                    ),
                    () => openReview(context, next, replace: true),
                    strong: r.mistakeAyat.isEmpty,
                  )
                : const SizedBox(height: 40),
          ),
        ] else if (r.review && r.counted) ...[
          const SizedBox(height: 8),
          Text(
            L10n.tr('خلصت مراجعة النهارده.', 'Today’s review is done.'),
            textAlign: TextAlign.center,
            style: SK.t(12, c: SK.text2),
          ),
        ],
      ],
    );
  }

  Widget _action(
    String icon,
    String label,
    VoidCallback onTap, {
    bool strong = false,
  }) => Semantics(
    label: label,
    child: PressScale(
      scale: 0.96,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: strong ? SK.candle : SK.surfaceSoft,
            border: Border.all(color: strong ? SK.candle : SK.glassBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Ico(icon, size: 16, color: strong ? SK.bg : SK.pearl),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SK.t(
                    12.5,
                    w: FontWeight.w700,
                    c: strong ? SK.bg : SK.pearl,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
