import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/scheduler.dart' show Ticker;
import 'package:material_ui/material_ui.dart';

import '../services/haptics.dart';
import '../theme.dart';
import 'ico.dart';

/// T-73 «الهلال»: AWBAH's navigation — a liquid-glass bar with a crescent
/// notch cut into its top edge. The notch follows the chosen tab on a spring,
/// and a lit orb rides in it holding that tab's icon.
///
/// Details: at rest the orb sits snugly in the notch; as it travels it rises
/// and the notch opens round it, so a clear ring of space goes with it and
/// closes again when it lands. It lengthens with its speed, and the 8-point
/// star etched inside it rolls as it moves; a single ripple of light leaves
/// the orb as it lands on a new tab. Nothing animates while the dock is at rest.
///
/// It is pulled like the iPhone's glass tab bar: touching it lifts and swells
/// it, it trails the finger on a tight spring (from wherever the bar is
/// touched), shows the tab under it with a light tick at each one, the whole
/// bar gives a little when pulled past its ends, and on release it springs to
/// the nearest tab with the speed it already had (a flick carries it further).
///
/// [tabs] are in app index order; [centre] is the index placed in the middle
/// (Today). The name is kept from T-26 so callers don't change.
class MihrabDock extends StatefulWidget {
  const MihrabDock({
    super.key,
    required this.tabs,
    required this.current,
    required this.onTap,
    this.centre = 3,
    this.labels = true,
  });
  final List<(String, String)> tabs;
  final int current;
  final ValueChanged<int> onTap;
  final int centre;
  final bool labels;

  static const barH = 62.0;

  /// Space above the bar that the orb rises into.
  static const lift = 22.0;
  static const orbR = 23.0;

  /// Inner side padding, so the end tabs' notch clears the rounded corners.
  static const pad = 26.0;

  /// The glass background is this much smaller than the dock: [trim] on each
  /// side, [trimV] above and below. Tabs, orb and touch areas keep their
  /// natural size and place.
  static const trim = 22.0;
  static const trimV = 3.0;

  @override
  State<MihrabDock> createState() => _MihrabDockState();
}

class _MihrabDockState extends State<MihrabDock> with TickerProviderStateMixin {
  // T-77: one ticker moves everything, so the orb, the notch and the icons can
  // never disagree, and a pull turns into the landing without a jump.
  late final Ticker _ticker = createTicker(_tick);
  final _frame = ValueNotifier(0);
  Duration? _lastTick;

  /// The orb's place in slots (0 = first slot in visual order) and its speed.
  double _x = 0, _v = 0;

  /// The slot the orb is resting on or heading to.
  double _goal = 0;

  /// 0 at rest … 1 travelling: how far the notch is open round the orb.
  double _open = 0;

  /// 0 … 1: lifted by the finger.
  double _swell = 0;

  /// How far the whole bar is dragged along past its ends, −1 … 1.
  double _pull = 0;

  // one-shot ripple on each change
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  bool _touch = false; // a finger is on the orb
  bool _held = false; // and it is pulling
  double _finger = 0; // where it is, in slots (may lie past the ends)
  int _hover = -1; // slot under the orb, for the tick
  bool _due = false; // a new tab was chosen: a ripple when the orb lands

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  double get _last => (widget.tabs.length - 1).toDouble();

  /// Where the finger holds the orb: past the ends it only gives a little.
  double get _hold => _finger < 0
      ? math.max(-0.22, _finger / 4)
      : _finger > _last
      ? _last + math.min(0.22, (_finger - _last) / 4)
      : _finger;

  void _wake() {
    if (_still) {
      // calm motion: straight to its place
      _x = _held ? _hold : _goal;
      _v = _open = _swell = _pull = 0;
      _due = false;
      _ticker.stop();
      _frame.value++;
      return;
    }
    if (_ticker.isActive) return;
    _lastTick = null;
    _ticker.start();
  }

  void _tick(Duration now) {
    final dt = _lastTick == null
        ? 1 / 120
        : ((now - _lastTick!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastTick = now;
    final to = _held ? _hold : _goal;
    // a tight spring behind the finger, a softer one to the tab
    final k = _held ? 1100.0 : 340.0, c = _held ? 62.0 : 31.0;
    final steps = math.max(1, (dt * 480).ceil());
    for (var i = 0; i < steps; i++) {
      _v += ((to - _x) * k - _v * c) * dt / steps;
      _x += _v * dt / steps;
    }
    double ease(double from, double to, double seconds) =>
        from + (to - from) * (1 - math.exp(-dt / seconds));
    final far = math.max(_v.abs() / 2.5, (to - _x).abs() / 0.3);
    final open = _held ? 1.0 : far.clamp(0.0, 1.0);
    _open = ease(_open, open, open > _open ? 0.05 : 0.11);
    final swell = _held || _touch ? 1.0 : 0.0;
    _swell = ease(_swell, swell, swell > _swell ? 0.06 : 0.11);
    final over = !_held
        ? 0.0
        : _finger < 0
        ? _finger
        : math.max(0.0, _finger - _last);
    final pull = over.sign * (1 - math.exp(-over.abs() / 0.8));
    _pull = ease(_pull, pull, 0.08);

    if (_held) {
      final h = _x.round().clamp(0, widget.tabs.length - 1);
      if (h != _hover) {
        _hover = h;
        Haptics.selectionClick();
      }
    }
    // on landing, not on leaving: on the way it looked like a second edge
    if (_due && !_held && (to - _x).abs() < 0.05) {
      _due = false;
      _pulse.forward(from: 0);
    }
    if ((to - _x).abs() < 0.001 &&
        _v.abs() < 0.02 &&
        (_open - open).abs() < 0.004 &&
        (_swell - swell).abs() < 0.004 &&
        (_pull - pull).abs() < 0.004) {
      _x = to;
      _v = 0;
      _open = _held ? 1 : 0;
      _swell = swell;
      _pull = pull;
      _ticker.stop();
    }
    _frame.value++;
  }

  /// Tabs in the order they are laid out (Today in the middle).
  List<int> get _order {
    final side = [
      for (var i = 0; i < widget.tabs.length; i++)
        if (i != widget.centre) i,
    ];
    final half = side.length ~/ 2;
    return [...side.take(half), widget.centre, ...side.skip(half)];
  }

  double _slotOf(int index) {
    final k = _order.indexOf(index);
    return (k < 0 ? 0 : k).toDouble();
  }

  @override
  void initState() {
    super.initState();
    _x = _goal = _slotOf(widget.current);
  }

  @override
  void didUpdateWidget(MihrabDock old) {
    super.didUpdateWidget(old);
    final to = _slotOf(widget.current);
    if (_held) return; // the finger has it: the release decides
    if (_goal == to) {
      // already there or on its way (a drag let go over this tab)
      if (old.current != widget.current) {
        _due = true;
        _wake();
      }
      return;
    }
    _goal = to;
    if (old.current == widget.current) {
      // the tab list changed, not the tab
      _x = to;
      _v = _open = 0;
      return;
    }
    _due = true;
    _wake();
  }

  /// A place on the dock → slots, honouring RTL (slot 0 is on the right there).
  double _slotAt(double dx, double sw, bool rtl) {
    final vis = (dx - MihrabDock.pad) / sw - 0.5;
    return rtl ? _last - vis : vis;
  }

  void _dragDown(double at) {
    if ((at - _x).abs() > 0.6) return;
    _touch = true;
    _wake();
  }

  void _dragStart(double at) {
    _finger = at;
    _hover = _x.round();
    setState(() => _held = true);
    _wake();
  }

  void _dragMove(double at) {
    _finger = at;
    _wake();
  }

  /// [speed] of the finger as it left, in slots a second.
  void _dragEnd(double speed) {
    _touch = false;
    if (!_held) {
      _wake(); // a plain tap: only the swell goes down
      return;
    }
    // a flick carries it on, to the next tab at most
    final k = (_finger + (speed * 0.12).clamp(-0.6, 0.6)).round().clamp(
      0,
      widget.tabs.length - 1,
    );
    _goal = k.toDouble();
    setState(() => _held = false);
    _wake();
    final i = _order[k];
    if (i != widget.current) widget.onTap(i);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final n = order.length;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dark = SK.isDark;
    const h = MihrabDock.barH + MihrabDock.lift;
    return SizedBox(
      height: h,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final sw = (w - MihrabDock.pad * 2) / n;
          // centre x of a (possibly fractional) slot, as drawn
          double xOf(double slot) {
            final vis = rtl ? (n - 1 - slot) : slot;
            return MihrabDock.pad + sw * (vis + 0.5);
          }

          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragDown: (d) =>
                _dragDown(_slotAt(d.localPosition.dx, sw, rtl)),
            onHorizontalDragStart: (d) =>
                _dragStart(_slotAt(d.localPosition.dx, sw, rtl)),
            onHorizontalDragUpdate: (d) =>
                _dragMove(_slotAt(d.localPosition.dx, sw, rtl)),
            onHorizontalDragEnd: (d) =>
                _dragEnd(d.velocity.pixelsPerSecond.dx / sw * (rtl ? -1 : 1)),
            // T-77: also called for every plain tap (the tap won): only a drag
            // that had really begun is let go
            onHorizontalDragCancel: () => _dragEnd(0),
            child: AnimatedBuilder(
              animation: Listenable.merge([_frame, _pulse]),
              builder: (context, _) {
                final cx = xOf(_x);
                final side = rtl ? -1 : 1;
                // speed → −1…1, signed the way it is seen to move
                final run = (_v / 14).clamp(-1.0, 1.0) * side;
                final st = run.abs();
                final shape = _NotchShape(
                  w: w,
                  cx: cx,
                  open: _open,
                  swell: _swell,
                  // less on small phones, so the end labels keep their room
                  inset: (MihrabDock.pad + sw / 2 - 37).clamp(
                    0.0,
                    MihrabDock.trim,
                  ),
                );
                // while held, the orb shows the tab it is over
                final shown = _held
                    ? order[_x.round().clamp(0, n - 1)]
                    : widget.current;
                final dock = Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(painter: _ShadowPainter(shape, dark)),
                    ),
                    Positioned.fill(
                      child: ClipPath(
                        clipper: _NotchClipper(shape),
                        child: BackdropFilter(
                          enabled: SK.blurScale > 0 && !SK.debugNoDockBlur,
                          filter: ImageFilter.compose(
                            outer: const ColorFilter.matrix(<double>[
                              1.25, -0.15, -0.1, 0, 0, //
                              -0.1, 1.25, -0.15, 0, 0, //
                              -0.15, -0.1, 1.25, 0, 0, //
                              0, 0, 0, 1, 0,
                            ]),
                            inner: ImageFilter.blur(
                              sigmaX: 22 * SK.blurScale,
                              sigmaY: 22 * SK.blurScale,
                            ),
                          ),
                          child: CustomPaint(
                            painter: _GlassPainter(shape, dark),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: MihrabDock.pad,
                      right: MihrabDock.pad,
                      bottom: 0,
                      height: MihrabDock.barH,
                      child: Row(
                        children: [
                          for (var k = 0; k < n; k++)
                            Expanded(
                              child: _slot(
                                order[k],
                                on: order[k] == shown,
                                away: (_x - k).abs(),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // the orb, centred on the notch
                    Positioned(
                      left: cx - _Orb.box / 2,
                      top: MihrabDock.lift + shape.orbY - _Orb.box / 2,
                      width: _Orb.box,
                      height: _Orb.box,
                      // the orb is the open tab's own button: a touch on its
                      // raised half must not fall through to the page behind
                      child: GestureDetector(
                        behavior: HitTestBehavior.deferToChild,
                        excludeFromSemantics: true,
                        onTap: () => widget.onTap(widget.current),
                        child: Transform.scale(
                          scale: 1 + _NotchShape.grow * _swell,
                          child: _Orb(
                            icon: widget.tabs[shown].$1,
                            stretch: st,
                            roll: _x * math.pi / 2 * side,
                            lean: run,
                            pulse: _pulse.isAnimating ? _pulse.value : 1,
                            dark: dark,
                            swap: _still
                                ? 0
                                : _held
                                ? 110
                                : 240,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
                return Transform.translate(
                  offset: Offset(_pull * 9 * side, 0),
                  child: dock,
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// [on]: the tab the orb shows. [away]: how far the orb is, in slots.
  Widget _slot(int i, {required bool on, required double away}) {
    final labels = widget.labels;
    // the icon makes way as the orb comes over it and is back once it has
    // passed: never both at once, never cut by the notch
    final t = ((away - 0.5) / 0.42).clamp(0.0, 1.0);
    final seen = t * t * (3 - 2 * t);
    return Semantics(
      selected: i == widget.current,
      button: true,
      label: widget.tabs[i].$2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onTap(i),
        child: _Press(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // the icon steps aside: the orb carries it
              Positioned(
                top: labels ? 12 : 20,
                child: Opacity(
                  opacity: seen,
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * seen,
                    child: Ico(widget.tabs[i].$1, size: 21, color: SK.text2),
                  ),
                ),
              ),
              if (labels)
                AnimatedPositioned(
                  duration: Duration(milliseconds: _still ? 0 : 420),
                  curve: Curves.easeOutCubic,
                  bottom: on ? 8 : 9,
                  left: 1,
                  right: 1,
                  child: AnimatedDefaultTextStyle(
                    duration: Duration(milliseconds: _still ? 0 : 130),
                    style: SK.t(
                      on ? 11 : 10.5,
                      w: on ? FontWeight.w700 : FontWeight.w400,
                      c: on ? (SK.isDark ? Tone.pearl : Tone.slab) : SK.text2,
                    ),
                    // a long word (Aujourd’hui) or big system text shrinks to its
                    // place instead of running into its neighbour
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      // its name is already on the tab itself
                      child: ExcludeSemantics(
                        child: Text(widget.tabs[i].$2, maxLines: 1),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A quick press-in for the side tabs (the bar itself never scales).
class _Press extends StatefulWidget {
  const _Press({required this.child});
  final Widget child;
  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _down = true),
    onPointerUp: (_) => setState(() => _down = false),
    onPointerCancel: (_) => setState(() => _down = false),
    child: AnimatedScale(
      scale: _down ? 0.9 : 1,
      duration: Duration(milliseconds: _down ? 90 : 260),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: widget.child,
    ),
  );
}

/// The bar's outline: a rounded bar with a crescent bowl cut into its top.
class _NotchShape {
  _NotchShape({
    required this.w,
    required this.cx,
    this.open = 0,
    this.swell = 0,
    this.inset = 0,
  });
  final double w, cx, open, swell, inset;

  /// Room the bowl needs between its centre and the bar's end.
  double get endRoom => ring + 2 + corner * 0.7;

  /// The bowl's radius: a snug ring at rest, a clear space while travelling.
  /// The orb is bigger under a finger, and the bowl grows by as much.
  double get ring => MihrabDock.orbR * (1 + grow * swell) + gap + 7 * open;

  /// How much a finger enlarges the orb.
  static const grow = 0.13;

  /// The bar's ends; the orb at an end tab gently pushes that end out.
  double get left => math.min(inset, math.max(0, cx - endRoom));
  double get right => w - math.min(inset, math.max(0, w - cx - endRoom));

  /// The orb's centre, below the bar's top edge: it rises as it travels.
  static const orbDy = 2.0;
  double get orbY => orbDy - 5 * open;
  static const gap = 5.5; // clear ring between the orb and the bowl
  static const shoulder = 15.0;
  static const corner = 24.0;

  /// Built once per frame, however many layers draw it.
  late final Path outline = _outline();

  // T-77: one continuous line. It was the bar minus the bowl (a boolean of two
  // paths), which could flicker for a frame where their edges met.
  Path _outline() {
    const v = MihrabDock.trimV;
    const t = MihrabDock.lift + v;
    const b = t + MihrabDock.barH - v * 2;
    const r = Radius.circular(corner);
    final depth = orbDy + MihrabDock.orbR + gap - v + 3 * open + 2 * swell;
    final rn = ring;
    final half = rn + shoulder;
    // near the ends the bowl is kept clear of the rounded corner: that side
    // gets a steeper (but still smooth) wall instead of cutting the corner
    const edge = corner * 0.7;
    final hl = math.max(rn + 2, math.min(half, cx - left - edge));
    final hr = math.max(rn + 2, math.min(half, right - edge - cx));
    final sl = hl - rn * 0.78, sr = hr - rn * 0.78;
    final cl = (cx - hl - left).clamp(0.0, corner);
    final cr = (right - cx - hr).clamp(0.0, corner);
    return Path()
      ..moveTo(left, t + cl)
      ..arcToPoint(Offset(left + cl, t), radius: Radius.circular(cl))
      ..lineTo(cx - hl, t)
      ..cubicTo(cx - hl + sl, t, cx - rn * 0.82, t + depth, cx, t + depth)
      ..cubicTo(cx + rn * 0.82, t + depth, cx + hr - sr, t, cx + hr, t)
      ..lineTo(right - cr, t)
      ..arcToPoint(Offset(right, t + cr), radius: Radius.circular(cr))
      ..lineTo(right, b - corner)
      ..arcToPoint(Offset(right - corner, b), radius: r)
      ..lineTo(left + corner, b)
      ..arcToPoint(Offset(left, b - corner), radius: r)
      ..close();
  }

  bool same(_NotchShape o) =>
      o.w == w &&
      o.cx == cx &&
      o.open == open &&
      o.swell == swell &&
      o.inset == inset;
}

class _NotchClipper extends CustomClipper<Path> {
  _NotchClipper(this.shape);
  final _NotchShape shape;
  @override
  Path getClip(Size size) => shape.outline;
  @override
  bool shouldReclip(_NotchClipper old) => !old.shape.same(shape);
}

class _ShadowPainter extends CustomPainter {
  _ShadowPainter(this.shape, this.dark);
  final _NotchShape shape;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      shape.outline.shift(const Offset(0, 8)),
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.4 : 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
  }

  @override
  bool shouldRepaint(_ShadowPainter old) =>
      !old.shape.same(shape) || old.dark != dark;
}

/// Liquid glass: a see-through body, a light pool, a sage caustic along the
/// bottom, a bright meniscus under the top edge (it dips into the notch) and a
/// diagonal specular rim — plus a soft glow inside the bowl under the orb.
class _GlassPainter extends CustomPainter {
  _GlassPainter(this.shape, this.dark);
  final _NotchShape shape;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final p = shape.outline;
    final rect = Rect.fromLTRB(shape.left, 0, shape.right, size.height);
    canvas.save();
    canvas.clipPath(p);
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [
                  Tone.pearl.withValues(alpha: 0.07),
                  Tone.obsidian.withValues(alpha: 0.80),
                  Tone.black.withValues(alpha: 0.90),
                ]
              : [
                  Colors.white.withValues(alpha: 0.92),
                  Tone.porcelain.withValues(alpha: 0.86),
                  Tone.shell.withValues(alpha: 0.90),
                ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
    // light pool that follows the orb: the bowl is lit from above
    final glow = Offset(shape.cx, MihrabDock.lift + 30);
    canvas.drawCircle(
      glow,
      70,
      Paint()
        ..shader = RadialGradient(
          colors: [
            SK.lilacSoft.withValues(alpha: dark ? 0.20 : 0.28),
            SK.lilacSoft.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glow, radius: 70)),
    );
    final pool = Offset(size.width * 0.18, MihrabDock.lift + 4);
    canvas.drawCircle(
      pool,
      size.width * 0.3,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: dark ? 0.12 : 0.4),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: pool, radius: size.width * 0.3)),
    );
    final cau = Rect.fromLTWH(0, size.height - 22, size.width, 22);
    canvas.drawRect(
      cau,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Tone.mist.withValues(alpha: 0),
            Tone.mist.withValues(alpha: dark ? 0.13 : 0.2),
          ],
        ).createShader(cau),
    );
    canvas.drawPath(
      p.shift(const Offset(0, 1.6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: dark ? 0.5 : 0.9),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.5],
        ).createShader(rect),
    );
    canvas.restore();
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [
                  Color(0xE6F2F5F5),
                  Color(0x33AEC0C0),
                  Color(0x1F696773),
                  Color(0x99AEC0C0),
                ]
              : const [
                  Tone.white,
                  Color(0x66AEC0C0),
                  Color(0x33696773),
                  Color(0xCCFFFFFF),
                ],
          stops: const [0, 0.4, 0.7, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      !old.shape.same(shape) || old.dark != dark;
}

/// The lit orb riding in the notch.
class _Orb extends StatelessWidget {
  const _Orb({
    required this.icon,
    required this.stretch,
    required this.roll,
    required this.lean,
    required this.pulse,
    required this.dark,
    required this.swap,
  });

  /// Milliseconds the icon takes to change: short under a finger, so two never
  /// pile up, and none in calm motion.
  final int swap;
  final String icon;
  final double stretch, roll, lean, pulse;
  final bool dark;

  /// Painted box (room for the halo and the ripple around the orb).
  static const box = 96.0;

  @override
  Widget build(BuildContext context) {
    // squash & stretch with speed; a slight lean into the direction of travel
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..rotateZ(lean * 0.06)
        ..scaleByDouble(1 + 0.12 * stretch, 1 - 0.08 * stretch, 1, 1),
      child: CustomPaint(
        painter: _OrbPainter(roll: roll, pulse: pulse, dark: dark),
        child: Center(
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: swap),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: ScaleTransition(
                scale: Tween(begin: 0.4, end: 1.0).animate(a),
                child: RotationTransition(
                  turns: Tween(begin: -0.08, end: 0.0).animate(a),
                  child: child,
                ),
              ),
            ),
            child: Ico(
              icon,
              key: ValueKey(icon),
              size: 23,
              color: dark ? Tone.obsidian : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({required this.roll, required this.pulse, required this.dark});
  final double roll, pulse;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const r = MihrabDock.orbR;
    final hi = dark
        ? Color.lerp(SK.lilacSoft, Colors.white, 0.45)!
        : SK.lilacSoft;
    final mid = dark ? SK.lilacSoft : SK.lilac;
    final lo = dark ? SK.lilac : SK.lilacDeep;

    // 1. halo, brighter for a moment after a change
    final boost = 1 - Curves.easeOut.transform(pulse);
    final halo = r + 16 + 6 * boost;
    canvas.drawCircle(
      c,
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            mid.withValues(alpha: (dark ? 0.32 : 0.26) + 0.22 * boost),
            mid.withValues(alpha: 0),
          ],
          stops: const [0.45, 1],
        ).createShader(Rect.fromCircle(center: c, radius: halo)),
    );
    // 2. one ripple of light leaving the orb
    if (pulse < 1) {
      final e = Curves.easeOutCubic.transform(pulse);
      canvas.drawCircle(
        c,
        r + 2 + 20 * e,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * (1 - e) + 0.4
          ..color = hi.withValues(alpha: 0.7 * (1 - e)),
      );
    }
    // 3. contact shadow under the orb
    canvas.drawCircle(
      c.translate(0, 3),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.45 : 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    final body = Rect.fromCircle(center: c, radius: r);
    // 4. body: lit from the top-left
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [hi, mid, lo],
          stops: const [0, 0.55, 1],
        ).createShader(body),
    );
    // 5. the 8-point star etched inside, rolling with the travel
    canvas.save();
    canvas.clipPath(Path()..addOval(body));
    canvas.translate(c.dx, c.dy);
    canvas.rotate(roll);
    final star = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: dark ? 0.26 : 0.22);
    for (final a in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.rotate(a);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: r * 1.3, height: r * 1.3),
        star,
      );
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero, r * 0.5, star);
    canvas.restore();
    // 6. inner shade along the bottom
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: dark ? 0.22 : 0.16),
          ],
          stops: const [0.55, 1],
        ).createShader(body),
    );
    // 7. specular highlight
    final spec = Rect.fromCenter(
      center: c.translate(-r * 0.3, -r * 0.48),
      width: r * 1.05,
      height: r * 0.58,
    );
    canvas.drawOval(
      spec,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.62),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(spec),
    );
    // 8. rim of light: bright at the top, fading round the sides
    canvas.drawCircle(
      c,
      r - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.8),
            Colors.white.withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.3),
          ],
          stops: const [0, 0.6, 1],
        ).createShader(body),
    );
  }

  /// Only the ball itself takes touches, not its halo.
  @override
  bool hitTest(Offset at) =>
      (at - const Offset(_Orb.box / 2, _Orb.box / 2)).distance <=
      MihrabDock.orbR + 4;

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.roll != roll || old.pulse != pulse || old.dark != dark;
}
