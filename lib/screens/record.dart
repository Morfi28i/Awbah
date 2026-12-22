import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/quran.dart' show uiDigits;
import '../data/settings.dart';
import '../data/sunnah_data.dart' show muhasabahChecks;
import '../services/haptics.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import 'achievements_screen.dart';
import 'features.dart' show DeedsScreen;
import 'more.dart' show FeaturePage;

/// T-72 (4): «سجلّي» — today's deeds, achievements and the nightly
/// self-reflection, one screen with three tabs (each was its own place).
class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key, this.initial = 0});

  /// 0 deeds · 1 achievements · 2 self-reflection
  final int initial;

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  late int tab = widget.initial.clamp(0, 2);

  @override
  Widget build(BuildContext context) {
    final names = [
      L10n.tr('الطاعات', 'Deeds'),
      L10n.tr('الإنجازات', 'Achievements'),
      L10n.tr('المحاسبة', 'Reflection'),
    ];
    return FeaturePage(
      title: L10n.tr('سجلّي', 'My record'),
      image: 'assets/bg/profile.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 999,
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                for (var i = 0; i < names.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == tab,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == tab) return;
                          Haptics.selectionClick();
                          setState(() => tab = i);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: i == tab
                                ? SK.lilac.withValues(alpha: 0.22)
                                : Colors.transparent,
                            border: Border.all(
                              color: i == tab
                                  ? SK.lilac.withValues(alpha: 0.7)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              names[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SK.t(
                                13,
                                w: i == tab ? FontWeight.w600 : FontWeight.w400,
                                c: i == tab ? SK.pearl : SK.text3,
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
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: KeyedSubtree(
              key: ValueKey(tab),
              child: switch (tab) {
                0 => const DeedsScreen(embedded: true),
                1 => const ActivityLogScreen(embedded: true),
                _ => const MuhasabahCard(),
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The nightly self-reflection checklist (moved from the Sunnah Oasis; same
/// storage key, reset each day).
class MuhasabahCard extends StatefulWidget {
  const MuhasabahCard({super.key});
  static const storeKey = 'sakina.f.muhasabah.v1';
  @override
  State<MuhasabahCard> createState() => _MuhasabahCardState();
}

class _MuhasabahCardState extends State<MuhasabahCard> {
  Map<String, bool> done = {};

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((sp) {
      final raw = sp.getString(MuhasabahCard.storeKey);
      var m = <String, bool>{};
      if (raw != null) {
        try {
          final d = jsonDecode(raw) as Map<String, dynamic>;
          if (d['day'] == Settings.dayKey()) {
            m = Map<String, bool>.from(d['items'] ?? {});
          }
        } catch (_) {}
      }
      if (mounted) setState(() => done = m);
    });
  }

  Future<void> _save() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      MuhasabahCard.storeKey,
      jsonEncode({'day': Settings.dayKey(), 'items': done}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = done.values.where((v) => v).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
          child: Text(
            L10n.tr(
              'محاسبة النفس المسائية: ${uiDigits(count)} من ${uiDigits(muhasabahChecks.length)}',
              'Nightly self-reflection: $count of ${muhasabahChecks.length}',
            ),
            style: SK.t(13, w: FontWeight.w700, c: SK.candle),
          ),
        ),
        Glass(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
          child: Column(
            children: [
              for (var i = 0; i < muhasabahChecks.length; i++)
                Container(
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : Border(top: BorderSide(color: SK.sep)),
                  ),
                  child: InkWell(
                    onTap: () {
                      Haptics.selectionClick();
                      final id = muhasabahChecks[i].$1;
                      setState(() => done[id] = !(done[id] ?? false));
                      _save();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(
                        children: [
                          Ico(
                            done[muhasabahChecks[i].$1] == true
                                ? 'check'
                                : 'circle',
                            size: 19,
                            color: done[muhasabahChecks[i].$1] == true
                                ? SK.candle
                                : SK.text3,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              L10n.tr(
                                muhasabahChecks[i].$2,
                                muhasabahChecks[i].$3,
                              ),
                              style: SK.t(13.5, h: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          L10n.tr(
            'بتتصفّر كل يوم، ومحفوظة على جهازك بس.',
            'Resets every day; kept on your device only.',
          ),
          textAlign: TextAlign.center,
          style: SK.t(11.5, c: SK.text3),
        ),
      ],
    );
  }
}

/// Days of missed Ramadan fasting still to make up (moved from the Sunnah
/// Oasis into the qada screen; same storage key).
class FastQadaCard extends StatefulWidget {
  const FastQadaCard({super.key});
  static const storeKey = 'sakina.f.fastQada.v1';
  @override
  State<FastQadaCard> createState() => _FastQadaCardState();
}

class _FastQadaCardState extends State<FastQadaCard> {
  int days = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((sp) {
      if (mounted) {
        setState(() => days = sp.getInt(FastQadaCard.storeKey) ?? 0);
      }
    });
  }

  Future<void> _set(int v) async {
    Haptics.selectionClick();
    setState(() => days = v.clamp(0, 9999));
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(FastQadaCard.storeKey, days);
  }

  @override
  Widget build(BuildContext context) => Glass(
    radius: 20,
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Ico('moon', size: 20, color: SK.candle),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                L10n.tr(
                  'أيام صيام القضاء المتبقية',
                  'Remaining Qada fasting days',
                ),
                style: SK.t(14, w: FontWeight.w600),
              ),
              Text(
                L10n.tr(
                  'يُستحب الإثنين والخميس والأيام البيض ١٣–١٥',
                  'Ideal on Mon/Thu & White Days 13–15',
                ),
                style: SK.t(11.5, c: SK.text3),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: L10n.tr('يوم أقل', 'One day less'),
          onPressed: days > 0 ? () => _set(days - 1) : null,
          icon: Ico('minus', size: 17, color: SK.candle),
        ),
        Text(
          uiDigits(days),
          style: SK.t(18, w: FontWeight.w700, c: SK.candle),
        ),
        IconButton(
          tooltip: L10n.tr('يوم زيادة', 'One day more'),
          onPressed: () => _set(days + 1),
          icon: Ico('plus', size: 17, color: SK.lilac),
        ),
      ],
    ),
  );
}
