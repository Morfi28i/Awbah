import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../services/haptics.dart';
import '../theme.dart';
import 'ico.dart';

/// T-73 «الهلال»: AWBAH's navigation — a liquid-glass bar with a crescent
/// notch cut into its top edge. The notch follows the chosen tab on a spring,
/// and a lit orb rides in it holding that tab's icon.
///
/// Details: the notch stretches and grows shallower while it travels and
/// settles back when it stops; the orb squashes with its speed, and the
/// 8-point star etched inside it rolls as it moves; a single ripple of light
/// leaves the orb on each change. Nothing animates while the dock is at rest.
///
/// The orb can also be held and dragged like a drop of liquid glass: the
/// notch follows the finger (rubber-banding past the ends), the orb swells a
/// little and shows the tab under it with a light tick at each tab, and on
/// release it springs to the nearest tab (a flick carries it one further).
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
  // the notch position, in slots (0 = first slot in visual order)
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
  );
  // one-shot ripple + icon pop on each change
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  // drag state: the finger holds the orb
  bool _held = false;
  double _dragV = 0; // slots/s, smoothed
  Duration? _lastT;
  int _hover = -1; // slot under the finger, for the tick

  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 380,
    damping: 27, // ≈0.7 of critical: one soft overshoot
  );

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
    _pos.value = _slotOf(widget.current);
  }

  @override
  void didUpdateWidget(MihrabDock old) {
    super.didUpdateWidget(old);
    final to = _slotOf(widget.current);
    if (old.current == widget.current && _pos.value == to) return;
    if (old.current == widget.current && !_pos.isAnimating) {
      _pos.value = to; // the tab list changed, not the tab
      return;
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _pos.value = to;
      return;
    }
    // released from a drag onto this tab: the drag's own spring is already
    // heading here, so only the ripple is added.
    if (_pos.isAnimating && (_pos.value - to).abs() < 1.2) {
      _pulse.forward(from: 0);
      return;
    }
    _pos.animateWith(SpringSimulation(_spring, _pos.value, to, _pos.velocity));
    _pulse.forward(from: 0);
  }

  /// Pixels → slots, honouring RTL (slot 0 is on the right there).
  double _toSlots(double dx, double sw, bool rtl) => dx / sw * (rtl ? -1 : 1);

  void _dragStart(DragStartDetails d) {
    _pos.stop();
    _dragV = 0;
    _lastT = d.sourceTimeStamp;
    _hover = _pos.value.round();
    setState(() => _held = true);
  }

  void _dragUpdate(DragUpdateDetails d, double sw, bool rtl, int n) {
    final ds = _toSlots(d.delta.dx, sw, rtl);
    final t = d.sourceTimeStamp;
    if (t != null && _lastT != null) {
      final dt = (t - _lastT!).inMicroseconds / 1e6;
      if (dt > 0) _dragV = _dragV * 0.6 + (ds / dt) * 0.4;
    }
    _lastT = t;
    final max = (n - 1).toDouble();
    var v = _pos.value + ds;
    // rubber band past the ends: a third of the finger's travel
    if (v < 0) {
      v = _pos.value < 0 ? _pos.value + ds / 3 : v / 3;
    } else if (v > max) {
      v = _pos.value > max ? _pos.value + ds / 3 : max + (v - max) / 3;
    }
    _pos.value = v.clamp(-0.4, max + 0.4);
    final k = _pos.value.round().clamp(0, n - 1);
    if (k != _hover) {
      _hover = k;
      Haptics.selectionClick();
    }
  }

  void _dragEnd(double velocitySlots, int n) {
    final order = _order;
    // a flick carries it on: project ~0.12 s ahead
    final k = (_pos.value + velocitySlots * 0.12).round().clamp(0, n - 1);
    final to = k.toDouble();
    setState(() => _held = false);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _pos.value = to;
    } else {
      _pos.animateWith(
        SpringSimulation(_spring, _pos.value, to, velocitySlots.clamp(-30, 30)),
      );
    }
    final i = order[k];
    if (i != widget.current) widget.onTap(i);
  }

  @override
  void dispose() {
    _pos.dispose();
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
            onHorizontalDragStart: _dragStart,
            onHorizontalDragUpdate: (d) => _dragUpdate(d, sw, rtl, n),
            onHorizontalDragEnd: (d) =>
                _dragEnd(_toSlots(d.velocity.pixelsPerSecond.dx, sw, rtl), n),
            onHorizontalDragCancel: () => _dragEnd(0, n),
            child: AnimatedBuilder(
              animation: Listenable.merge([_pos, _pulse]),
              builder: (context, _) {
                final cx = xOf(_pos.value);
                final vel = _held ? _dragV : _pos.velocity;
                // speed in slots/s → 0..1 «stretch» while travelling
                final st = (vel.abs() / 14).clamp(0.0, 1.0);
                final shape = _NotchShape(
                  w: w,
                  cx: cx,
                  stretch: st,
                  // less on small phones, so the end labels keep their room
                  inset: (MihrabDock.pad + sw / 2 - 37).clamp(
                    0.0,
                    MihrabDock.trim,
                  ),
                );
                final dir = (rtl ? -1 : 1) * vel.sign;
                // while held, the orb shows the tab under the finger
                final shown = _held
                    ? order[_pos.value.round().clamp(0, n - 1)]
                    : widget.current;
                return Stack(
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
                          for (final i in order) Expanded(child: _slot(i)),
                        ],
                      ),
                    ),
                    // the orb, centred on the notch
                    Positioned(
                      left: cx - _Orb.box / 2,
                      top: MihrabDock.lift + _NotchShape.orbDy - _Orb.box / 2,
                      width: _Orb.box,
                      height: _Orb.box,
                      child: IgnorePointer(
                        child: AnimatedScale(
                          scale: _held ? 1.12 : 1,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutBack,
                          child: _Orb(
                            icon: widget.tabs[shown].$1,
                            stretch: st,
                            roll: _pos.value * math.pi / 2 * (rtl ? -1 : 1),
                            lean: dir * st,
                            pulse: _pulse.isAnimating ? _pulse.value : 1,
                            dark: dark,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _slot(int i) {
    final on = i == widget.current;
    final labels = widget.labels;
    return Semantics(
      selected: on,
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
              AnimatedPositioned(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                top: on ? 2 : (labels ? 12 : 20),
                child: AnimatedOpacity(
                  opacity: on ? 0 : 1,
                  duration: Duration(milliseconds: on ? 140 : 320),
                  child: AnimatedScale(
                    scale: on ? 0.5 : 1,
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutBack,
                    child: Ico(widget.tabs[i].$1, size: 21, color: SK.text3),
                  ),
                ),
              ),
              if (labels)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  bottom: on ? 8 : 9,
                  left: 1,
                  right: 1,
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 260),
                    style: SK.t(
                      on ? 11 : 10.5,
                      w: on ? FontWeight.w700 : FontWeight.w400,
                      c: on
                          ? (SK.isDark
                                ? Tone.pearl
                                : Tone.slab)
                          : SK.text3,
                    ),
                    // a long word (Aujourd’hui) or big system text shrinks to its
                    // place instead of running into its neighbour
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(widget.tabs[i].$2, maxLines: 1),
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
    required this.stretch,
    this.inset = 0,
  });
  final double w, cx, stretch, inset;

  /// Room the bowl needs between its centre and the bar's end.
  static const endRoom = MihrabDock.orbR + gap + 2 + corner * 0.7;

  /// The bar's ends; the orb at an end tab gently pushes that end out.
  double get left => math.min(inset, math.max(0, cx - endRoom));
  double get right => w - math.min(inset, math.max(0, w - cx - endRoom));

  /// The orb's centre sits this far below the bar's top edge.
  static const orbDy = 2.0;
  static const gap = 5.5; // clear ring between the orb and the bowl
  static const shoulder = 15.0;
  static const corner = 24.0;

  Path path() {
    const v = MihrabDock.trimV;
    const t = MihrabDock.lift + v;
    final bar = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(left, t, right, t + MihrabDock.barH - v * 2),
          const Radius.circular(corner),
        ),
      );
    // shallower and wider while travelling, like liquid being pushed
    final depth = (orbDy + MihrabDock.orbR + gap - v) * (1 - 0.28 * stretch);
    final rn = MihrabDock.orbR + gap;
    final half = (rn + shoulder) * (1 + 0.16 * stretch);
    // near the ends the bowl is kept clear of the rounded corner: that side
    // gets a steeper (but still smooth) wall instead of cutting the corner
    const edge = corner * 0.7;
    final hl = math.max(rn + 2, math.min(half, cx - left - edge));
    final hr = math.max(rn + 2, math.min(half, right - edge - cx));
    final sl = hl - rn * 0.78, sr = hr - rn * 0.78;
    final bowl = Path()
      ..moveTo(cx - hl, t - 40)
      ..lineTo(cx - hl, t)
      ..cubicTo(cx - hl + sl, t, cx - rn * 0.82, t + depth, cx, t + depth)
      ..cubicTo(cx + rn * 0.82, t + depth, cx + hr - sr, t, cx + hr, t)
      ..lineTo(cx + hr, t - 40)
      ..close();
    return Path.combine(PathOperation.difference, bar, bowl);
  }

  bool same(_NotchShape o) =>
      o.w == w && o.cx == cx && o.stretch == stretch && o.inset == inset;
}

class _NotchClipper extends CustomClipper<Path> {
  _NotchClipper(this.shape);
  final _NotchShape shape;
  @override
  Path getClip(Size size) => shape.path();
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
      shape.path().shift(const Offset(0, 8)),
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
    final p = shape.path();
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
                  Tone.obsidian.withValues(alpha: 0.72),
                  Tone.black.withValues(alpha: 0.84),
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
  });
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
        ..scaleByDouble(1 + 0.14 * stretch, 1 - 0.09 * stretch, 1, 1),
      child: CustomPaint(
        painter: _OrbPainter(roll: roll, pulse: pulse, dark: dark),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            switchInCurve: Curves.easeOutBack,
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

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.roll != roll || old.pulse != pulse || old.dark != dark;
}
