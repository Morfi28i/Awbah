import 'package:material_ui/material_ui.dart';

import '../services/haptics.dart';
import '../theme.dart';
import 'ico.dart';

/// T-74: AWBAH's one list language. A quiet grouped card, tinted squircle
/// icons, the current value at the end of the row, and hairlines that start
/// where the text starts.

/// The tinted square an icon sits on in a list row. The tone follows the
/// icon, so the same thing keeps its colour on every screen.
class ProIcon extends StatelessWidget {
  const ProIcon(this.icon, {super.key, this.size = 30});
  final String icon;
  final double size;

  /// AWBAH's palette only: sage, teal, slate, charcoal, mist, smoke. All dark
  /// enough for a white glyph.
  static const tones = [
    Tone.iconSage,
    Tone.iconTeal,
    Tone.iconPlum,
    Tone.iconInk,
    Tone.iconMist,
    Tone.iconMoss,
  ];

  static const _byIcon = {
    'bell': 0,
    'qibla': 0,
    'check': 0,
    'user': 0,
    'khushoo': 0,
    'sliders': 1,
    'cal': 1,
    'heart': 1,
    'cloud': 1,
    'quran': 1,
    'sound': 2,
    'radio': 1,
    'gear': 2,
    'info': 2,
    'folder': 2,
    'bookmark': 2,
    'pin': 3,
    'moon': 3,
    'alarm': 3,
    'star': 3,
    'download': 3,
    'beads': 4,
    'translate': 4,
    'car': 4,
    'grid': 4,
    'mail': 4,
    'sunrise': 5,
    'loop': 5,
    'calc': 5,
    'share': 5,
    'hands': 5,
  };

  static Color toneOf(String icon) =>
      tones[_byIcon[icon] ??
          icon.codeUnits.fold<int>(0, (a, b) => a + b) % tones.length];

  @override
  Widget build(BuildContext context) {
    final c = toneOf(icon);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(c, Colors.white, 0.10)!, c],
        ),
      ),
      child: Center(
        child: Ico(icon, size: size * 0.55, color: Colors.white),
      ),
    );
  }
}

/// A grouped card of rows. [inset] is where the hairlines start (42 lines up
/// with the text of a [ProRow]; 0 for rows with no icon).
class ProGroup extends StatelessWidget {
  const ProGroup({
    super.key,
    required this.children,
    this.inset = 42,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
  });
  final List<Widget> children;
  final double inset;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: SK.card,
      borderRadius: BorderRadius.circular(24),
      border: SK.isDark
          ? null
          : Border.all(color: const Color(0x14363946), width: 0.6),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: EdgeInsetsDirectional.only(start: inset),
                    child: Container(height: 0.6, color: SK.sep),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// One row: icon, title, an optional line under it, the value at the end.
class ProRow extends StatelessWidget {
  const ProRow({
    super.key,
    required this.icon,
    required this.title,
    this.sub,
    this.value,
    this.onTap,
    this.leading,
    this.trailing,
    this.danger = false,
  });
  final String icon;
  final String title;
  final String? sub;
  final String? value;
  final VoidCallback? onTap;

  /// In place of [icon] (a face, a brand mark) and of the arrow.
  final Widget? leading, trailing;

  /// Something that cannot be undone.
  final bool danger;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null ? true : null,
    child: InkWell(
      onTap: onTap == null
          ? null
          : () {
              Haptics.selectionClick();
              onTap!();
            },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              leading ?? ProIcon(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SK.t(15.5, c: danger ? SK.danger : null),
                    ),
                    if (sub != null && sub!.isNotEmpty)
                      Text(
                        sub!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(12, c: SK.text3),
                      ),
                  ],
                ),
              ),
              if (value != null && value!.isNotEmpty) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SK.t(13.5, c: SK.text3),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              trailing ?? Ico('fwd', size: 13, color: SK.text3),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One row with a switch at the end; the whole row flips it.
class ProSwitchRow extends StatelessWidget {
  const ProSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    this.sub,
    required this.value,
    required this.onChanged,
  });
  final String icon;
  final String title;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: () {
          Haptics.selectionClick();
          onChanged(!value);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                ProIcon(icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: SK.t(15.5)),
                      if (sub != null && sub!.isNotEmpty)
                        Text(sub!, style: SK.t(12, c: SK.text3)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: value,
                  onChanged: (v) {
                    Haptics.selectionClick();
                    onChanged(v);
                  },
                  activeTrackColor: SK.lilacDeep,
                  activeThumbColor: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The heading over a [ProGroup], with an optional word at the end of the line.
class ProLabel extends StatelessWidget {
  const ProLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 22, 14, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: SK.t(13.5, w: FontWeight.w600, c: SK.text2),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}
