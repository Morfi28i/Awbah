part of '../quran_reader.dart';

/// Hides the bars while reading down, brings them back on scroll up or a tap on the page.
mixin _ChromeToggle<T extends StatefulWidget> on State<T> {
  bool chrome = true;
  bool onScroll(UserScrollNotification n) {
    if (n.direction == ScrollDirection.reverse && chrome) {
      setState(() => chrome = false);
    }
    if (n.direction == ScrollDirection.forward && !chrome) {
      setState(() => chrome = true);
    }
    return false;
  }

  void toggleChrome() => setState(() => chrome = !chrome);

  Widget slide({required bool top, required Widget child, bool keep = false}) =>
      AnimatedSlide(
        offset: chrome || keep ? Offset.zero : Offset(0, top ? -1.2 : 1.2),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        child: child,
      );
}

/// Raw two-pointer [Listener] for conflict-free 2-finger pinch-to-zoom.
/// Because it tracks active pointer IDs outside the GestureArena, 1-finger vertical
/// scrolling and 1-finger horizontal [PageView] swiping NEVER conflict.
class _TwoFingerPinchZoom extends StatefulWidget {
  const _TwoFingerPinchZoom({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onActiveChanged,
    required this.child,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final ValueChanged<bool>? onActiveChanged;
  final Widget child;

  @override
  State<_TwoFingerPinchZoom> createState() => _TwoFingerPinchZoomState();
}

class _TwoFingerPinchZoomState extends State<_TwoFingerPinchZoom> {
  final Map<int, Offset> _pointers = <int, Offset>{};
  double? _baseDistance;
  double _baseValue = 26;
  int? _lastHapticStep;
  bool _active = false;

  void _anchorTwoPointers() {
    if (_pointers.length < 2) return;
    final it = _pointers.values.iterator;
    it.moveNext();
    final p0 = it.current;
    it.moveNext();
    final p1 = it.current;
    final dist = (p0 - p1).distance;
    if (dist > 8.0) {
      _baseDistance = dist;
      _baseValue = widget.value;
      _lastHapticStep = widget.value.round();
      if (!_active) {
        _active = true;
        widget.onActiveChanged?.call(true);
      }
    }
  }

  void _releaseIfNeeded() {
    if (_pointers.length >= 2) {
      _anchorTwoPointers();
      return;
    }
    _baseDistance = null;
    if (_active) {
      _active = false;
      widget.onActiveChanged?.call(false);
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _anchorTwoPointers();
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.position;
    if (_pointers.length < 2) return;
    if (_baseDistance == null || _baseDistance! <= 8.0) {
      _anchorTwoPointers();
      return;
    }
    final it = _pointers.values.iterator;
    it.moveNext();
    final p0 = it.current;
    it.moveNext();
    final p1 = it.current;
    final dist = (p0 - p1).distance;
    final scale = (dist / _baseDistance!).clamp(0.35, 2.8);
    final next = (_baseValue * scale).clamp(widget.min, widget.max);
    if ((next - widget.value).abs() >= 0.12) {
      widget.onChanged(next);
      final step = next.round();
      if (_lastHapticStep != step) {
        _lastHapticStep = step;
        Haptics.selectionClick();
      }
    }
  }

  void _onPointerUpOrCancel(PointerEvent e) {
    _pointers.remove(e.pointer);
    _releaseIfNeeded();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _onPointerDown,
    onPointerMove: _onPointerMove,
    onPointerUp: _onPointerUpOrCancel,
    onPointerCancel: _onPointerUpOrCancel,
    child: widget.child,
  );
}

class _ZoomHudPill extends StatelessWidget {
  const _ZoomHudPill({required this.visible, required this.size});
  final bool visible;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: AnimatedScale(
        scale: visible ? 1.0 : 0.92,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: LilacGlass(
          radius: 999,
          blur: 20,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Ico('quran', size: 14, color: SK.candle),
              const SizedBox(width: 6),
              Text(
                L10n.tr(
                  'حجم الخط، ${arabicDigits(size.round())}',
                  'Font size · ${size.round()}',
                ),
                style: SK.t(12.5, w: FontWeight.w600, c: SK.pearl),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ---------- surah reader (continuous) ----------
