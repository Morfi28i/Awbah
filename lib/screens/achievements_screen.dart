import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/quran.dart' show KhatmaPlan, uiDigits;
import '../data/settings.dart';
import '../services/achievements.dart';
import '../services/haptics.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/motion.dart';
import 'more.dart';

/// Worship & Achievement Log screen showing completed prayers, adhkar, tasbih
/// milestones, Khatmas, and the user's progressive momentum tier (1..4).
class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  ActivityKind? _filter;
  int _khatmas = 0;

  @override
  void initState() {
    super.initState();
    Achievements.I.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
    KhatmaPlan.load().then((p) {
      if (mounted && p != null) setState(() => _khatmas = p.completed);
    });
    Achievements.I.addListener(_refresh);
  }

  @override
  void dispose() {
    Achievements.I.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final a = Achievements.I;
    final tier = a.momentumTier;
    final items = _filter == null
        ? a.entries
        : a.entries.where((e) => e.kind == _filter).toList();
    final tierColor = switch (tier) {
      4 => SK.candle,
      3 => SK.lilac,
      2 => SK.lilacSoft,
      _ => SK.text2,
    };

    return FeaturePage(
      title: L10n.tr('سجلّ العبادات والإنجازات', 'Worship & Achievement Log'),
      image: 'assets/bg/profile.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Progressive rank / rate header
          Glass(
            radius: 22,
            border: tierColor.withValues(alpha: 0.40),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tierColor.withValues(alpha: 0.16),
                        border: Border.all(
                          color: tierColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Center(
                        child: Ico(
                          tier >= 4 ? 'crown' : 'star',
                          size: 20,
                          color: tierColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            L10n.tr(
                              'درجة التشجيع الحالية: المستوى ${uiDigits(tier)} من ٤',
                              'Current Celebration Tier: $tier of 4',
                            ),
                            style: SK.t(14.5, w: FontWeight.w700, c: tierColor),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.rankTitle,
                            style: SK.t(12, c: SK.text2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var i = 1; i <= 4; i++) ...[
                      if (i > 1) const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: i <= tier
                                ? tierColor
                                : SK.glassBorder.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _statChip(
                      'star',
                      L10n.tr(
                        '${uiDigits(s.totalPrayed)} صلاة',
                        '${s.totalPrayed} prayers',
                      ),
                    ),
                    _statChip(
                      'flame',
                      L10n.tr(
                        '${uiDigits(s.streak)} يوم تتابع',
                        '${s.streak}-day streak',
                      ),
                    ),
                    _statChip(
                      'beads',
                      L10n.tr(
                        '${uiDigits(s.tasbihTotal)} تسبيحة',
                        '${s.tasbihTotal} tasbih',
                      ),
                    ),
                    _statChip(
                      'quran',
                      L10n.tr(
                        '${uiDigits(_khatmas)} ختمة',
                        '$_khatmas khatma(s)',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Category filter pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip(null, L10n.tr('الكل', 'All')),
                const SizedBox(width: 8),
                _filterChip(
                  ActivityKind.prayer,
                  L10n.tr('الصلوات', 'Prayers'),
                ),
                const SizedBox(width: 8),
                _filterChip(
                  ActivityKind.adhkar,
                  L10n.tr('الأذكار', 'Adhkar'),
                ),
                const SizedBox(width: 8),
                _filterChip(
                  ActivityKind.tasbih,
                  L10n.tr('التسبيح', 'Tasbih'),
                ),
                const SizedBox(width: 8),
                _filterChip(
                  ActivityKind.khatma,
                  L10n.tr('الختمات', 'Khatmas'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. Chronological worship entries
          if (items.isEmpty)
            Glass(
              radius: 20,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Ico('star', size: 28, color: SK.candle),
                  const SizedBox(height: 8),
                  Text(
                    L10n.tr(
                      'يبدأ سجلّك هنا مع أول صلاة أو ذكر أو تسبيح تسجّله اليوم',
                      'Your worship log grows as you mark prayers, adhkar, tasbih, and khatmas.',
                    ),
                    textAlign: TextAlign.center,
                    style: SK.t(13, c: SK.text2, h: 1.5),
                  ),
                ],
              ),
            )
          else
            Glass(
              radius: 20,
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) Container(height: 1, color: SK.sep),
                    _entryRow(items[i]),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _statChip(String ico, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: SK.surfaceSoft,
          border: Border.all(color: SK.glassBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Ico(ico, size: 13, color: SK.candle),
            const SizedBox(width: 5),
            Text(text, style: SK.t(11.5, w: FontWeight.w600)),
          ],
        ),
      );

  Widget _filterChip(ActivityKind? kind, String label) {
    final active = _filter == kind;
    return PressScale(
      onTap: () {
        Haptics.selectionClick();
        setState(() => _filter = kind);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: active ? SK.candle.withValues(alpha: 0.18) : SK.surfaceSoft,
          border: Border.all(
            color: active ? SK.candle.withValues(alpha: 0.5) : SK.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: SK.t(
            12.5,
            w: active ? FontWeight.w700 : FontWeight.w400,
            c: active ? SK.candle : SK.text2,
          ),
        ),
      ),
    );
  }

  Widget _entryRow(ActivityEntry e) {
    final ico = switch (e.kind) {
      ActivityKind.prayer => 'mihrab',
      ActivityKind.adhkar => 'shield',
      ActivityKind.tasbih => 'beads',
      ActivityKind.khatma => 'quran',
    };
    final accent = switch (e.tier) {
      4 => SK.candle,
      3 => SK.lilac,
      2 => SK.lilacSoft,
      _ => SK.text2,
    };
    final dt = e.at;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final stamp = L10n.tr(
      '${uiDigits(dt.day)}/${uiDigits(dt.month)} · ${uiDigits(int.parse(hh))}:${uiDigits(int.parse(mm))}',
      '${dt.month}/${dt.day} · $hh:$mm',
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.14),
            ),
            child: Center(child: Ico(ico, size: 16, color: accent)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.title, style: SK.t(13.5, w: FontWeight.w600)),
                if (e.detail.isNotEmpty)
                  Text(e.detail, style: SK.t(11.5, c: SK.text2)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(stamp, style: SK.t(10.5, c: SK.text3)),
              if (e.tier >= 2)
                Text(
                  L10n.tr('درجة ${uiDigits(e.tier)}', 'Tier ${e.tier}'),
                  style: SK.t(10, w: FontWeight.w600, c: accent),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
