part of '../quran_reader.dart';

/// T-26: remembers where the finger went down so the ayah popup can open
/// right beside the tapped ayah; a real drag (scroll) dismisses it.
class AyahTapTracker {
  Offset? at;
  Offset? _down;
  void down(PointerDownEvent e) => at = _down = e.position;
  bool moved(PointerMoveEvent e) =>
      _down != null && (e.position - _down!).distance > 28;
}

/// Positions [child] beside [anchor]: above it when the ayah is low on the
/// screen, below it otherwise, with a pointed mihrab tip aimed at the ayah.
/// It grows out of the tapped point (scale + fade) — no bottom sheet.
class AyahPopup extends StatefulWidget {
  const AyahPopup({super.key, required this.anchor, required this.child});
  final Offset? anchor;
  final Widget child;

  @override
  State<AyahPopup> createState() => _AyahPopupState();
}

class _AyahPopupState extends State<AyahPopup> {
  // T-37: pin the anchor of the ayah that opened the popup, so tapping one of
  // its own actions (which also reaches the page's pointer tracker) never
  // makes the panel jump to the finger.
  late final Offset? anchor = widget.anchor;
  Widget get child => widget.child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final mq = MediaQuery.of(context);
      final size = box.biggest;
      final w = math.min(340.0, size.width - 24);
      final p = anchor ?? Offset(size.width / 2, size.height * 0.6);
      final above = p.dy > size.height * 0.5;
      final left = (p.dx - w / 2).clamp(12.0, size.width - w - 12);
      final tipX = (p.dx - left).clamp(26.0, w - 26);
      const gap = 30.0;
      final reduce = mq.disableAnimations;
      return Stack(
        children: [
          Positioned(
            left: left,
            width: w,
            top: above ? null : math.min(p.dy + gap, size.height - 190),
            bottom: above
                ? math.min(
                    size.height - p.dy + gap,
                    size.height - mq.padding.top - 190,
                  )
                : null,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: reduce ? 1 : 0, end: 1),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              builder: (_, t, c) => Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.82 + 0.18 * t,
                  alignment: Alignment((tipX / w) * 2 - 1, above ? 1 : -1),
                  child: c,
                ),
              ),
              child: CustomPaint(painter: _PopupTip(tipX, above), child: child),
            ),
          ),
        ],
      );
    },
  );
}

class _PopupTip extends CustomPainter {
  _PopupTip(this.x, this.down);
  final double x;
  final bool down; // tip points down (popup above the ayah)
  @override
  void paint(Canvas canvas, Size s) {
    final y = down ? s.height - 1 : 1.0;
    final d = down ? 1.0 : -1.0;
    final tip = Path()
      ..moveTo(x - 13, y)
      ..quadraticBezierTo(x - 4, y + d * 4, x, y + d * 13)
      ..quadraticBezierTo(x + 4, y + d * 4, x + 13, y)
      ..close();
    canvas.drawPath(tip, Paint()..color = const Color(0xF5161A1E));
    canvas.drawPath(
      Path()
        ..moveTo(x - 13, y)
        ..quadraticBezierTo(x - 4, y + d * 4, x, y + d * 13)
        ..quadraticBezierTo(x + 4, y + d * 4, x + 13, y),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x80AEC0C0),
    );
    canvas.drawCircle(Offset(x, y + d * 21), 2.4, Paint()..color = SK.candle);
  }

  @override
  bool shouldRepaint(_PopupTip o) => o.x != x || o.down != down;
}

/// The ayah's quick actions, in AWBAH's glass: a header with the surah & ayah
/// in a small arch, and the actions as round glass wells.
class AyahActionBar extends StatelessWidget {
  const AyahActionBar({
    super.key,
    required this.surah,
    required this.a,
    required this.onPlay,
    required this.onChanged,
    required this.onClose,
  });
  final Surah surah;
  final int a;
  final VoidCallback onPlay;
  final VoidCallback onChanged;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    final st = Settings.I;
    final key = '${surah.n}:$a';
    final saved = st.ayahBookmarks.contains(key);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // T-37: «قوس الإجراءات» — the five actions sit on a pointed mihrab arch,
    // «استمع» crowns the apex, the reference rests on the arch's sill and the
    // panel is closed from a candle diamond on the sill (no corner X).
    final acts = <(String, String, VoidCallback, bool)>[
      (
        'book',
        L10n.tr('التفسير', 'Tafsir'),
        () => _show(
          context,
          L10n.tr(
            'التفسير الميسّر · ${surah.name} ${arabicDigits(a)}',
            'Tafsir al-Muyassar · ${surah.displayName} $a',
          ),
          _fetch(surah.n, a, 'ar.muyassar'),
        ),
        false,
      ),
      (
        'bookmark',
        saved ? L10n.tr('محفوظة', 'Saved') : L10n.tr('احفظ', 'Save'),
        () {
          saved ? st.ayahBookmarks.remove(key) : st.ayahBookmarks.add(key);
          st.save();
          onChanged();
        },
        saved,
      ),
      ('play', L10n.tr('استمع', 'Listen'), onPlay, true),
      // T-51: recite from memory right here on the page
      (
        'mic',
        L10n.tr('سمّع', 'Recite'),
        () {
          onClose();
          TasmeeLive.I.begin(surah, a);
        },
        true,
      ),
      (
        'share',
        L10n.tr('مشاركة', 'Share'),
        () => showQuranShareSheet(
          context,
          title: 'سورة ${surah.name}',
          subtitle: 'الآية ${arabicDigits(a)}',
          text: surah.ayat[a - 1],
          sura: surah.n,
          ayah: a,
        ),
        false,
      ),
      (
        'grid',
        L10n.tr('المزيد', 'More'),
        () => showAyahMenu(
          context,
          surah,
          a,
          onChanged: onChanged,
          playFromHere: onPlay,
        ),
        false,
      ),
    ];
    // fraction across the width, and drop from the apex (px) for each stone
    // T-51: six stones — «استمع» and «سمّع» crown the arch side by side
    const fx = [0.085, 0.245, 0.415, 0.585, 0.755, 0.915];
    const dy = [70.0, 34.0, 4.0, 4.0, 34.0, 70.0];
    const h = 176.0;
    Widget stone(int i, double w) {
      final (icon, label, onTap, hot) = acts[i];
      final apex = i == 2 || i == 3;
      final d = apex ? 46.0 : 40.0;
      final f = rtl ? 1 - fx[i] : fx[i];
      return Positioned(
        left: f * w - 30,
        top: 10 + dy[i],
        width: 60,
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.selectionClick();
              onTap();
              // Any action that opens something (listen, recite, tafsir,
              // share, more) puts the popup away by itself; «احفظ» is a
              // toggle, so its new state stays in view.
              if (icon != 'bookmark') onClose();
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: d,
                  height: d,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: apex
                        ? SK.candle
                        : hot
                        ? Tone.mist
                        : Tone.coal,
                    border: Border.all(
                      color: apex ? Tone.pearl : const Color(0x80AEC0C0),
                      width: apex ? 1.4 : 1,
                    ),
                    boxShadow: apex
                        ? [
                            BoxShadow(
                              color: SK.candle.withValues(alpha: 0.45),
                              blurRadius: 18,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Ico(
                      icon,
                      size: apex ? 22 : 17,
                      color: apex || hot ? Tone.obsidian : Tone.pearl,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: SK.t(
                    10.5,
                    w: apex ? FontWeight.w700 : FontWeight.w500,
                    c: apex ? SK.candle : const Color(0xCCF2F5F5),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ClipPath(
      clipper: const _ArchClip(),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: SizedBox(
          height: h,
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _ArchPanelPainter(fx, dy)),
                  ),
                  for (var i = 0; i < acts.length; i++) stone(i, w),
                  // the sill: reference + candle-diamond close
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 10,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            L10n.tr(
                              'آية ${arabicDigits(a)} من ${surah.name}',
                              'Ayah $a of ${surah.displayName}',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SK.t(12, w: FontWeight.w600, c: Tone.mist),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Semantics(
                          button: true,
                          label: L10n.tr('إغلاق', 'Close'),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onClose,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Transform.rotate(
                                angle: math.pi / 4,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: SK.candle),
                                    color: const Color(0x33000000),
                                  ),
                                  child: Transform.rotate(
                                    angle: -math.pi / 4,
                                    child: Center(
                                      child: Ico(
                                        'close',
                                        size: 10,
                                        color: SK.candle,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Outline of the ayah actions panel: a rounded card (was a pointed arch).
Path _archPath(Size s) => Path()
  ..addRRect(
    RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(28)),
  );

class _ArchClip extends CustomClipper<Path> {
  const _ArchClip();
  @override
  Path getClip(Size size) => _archPath(size);
  @override
  bool shouldReclip(_ArchClip old) => false;
}

class _ArchPanelPainter extends CustomPainter {
  const _ArchPanelPainter(this.fx, this.dy);
  final List<double> fx;
  final List<double> dy;
  @override
  void paint(Canvas canvas, Size s) {
    final outline = _archPath(s);
    canvas.drawPath(
      outline,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFA0E1015), Color(0xFC06070B), Tone.black],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0x99AEC0C0),
    );
    // the inner arch the stones rest on (dashed hairline through their centres)
    final inner = Path()..moveTo(fx[0] * s.width, 10 + dy[0] + 20);
    for (var i = 1; i < fx.length; i++) {
      final r = i == 2 ? 25.0 : 20.0;
      inner.lineTo(fx[i] * s.width, 10 + dy[i] + r);
    }
    final hair = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x55696773);
    for (final m in inner.computeMetrics()) {
      for (var t = 0.0; t < m.length; t += 7) {
        canvas.drawPath(m.extractPath(t, t + 3.5), hair);
      }
    }
    // sill hairline with a centre diamond
    final y = s.height - 38;
    canvas.drawLine(
      Offset(s.width * 0.18, y),
      Offset(s.width * 0.82, y),
      Paint()
        ..strokeWidth = 1
        ..color = const Color(0x40AEC0C0),
    );
    canvas.save();
    canvas.translate(s.width / 2, y);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(
      const Rect.fromLTWH(-2.5, -2.5, 5, 5),
      Paint()..color = SK.candle,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArchPanelPainter o) => false;
}
