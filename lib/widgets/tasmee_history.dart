// T-51: «سجل التسميع» — streak, recent sessions and the ayat that keep
// slipping, all kept on this device only.

import 'package:material_ui/material_ui.dart';

import '../data/days.dart';
import '../data/l10n.dart';
import '../data/quran.dart';
import '../services/tasmee/tasmee_history.dart';
import '../services/tasmee/tasmee_live.dart';
import '../theme.dart';
import 'motion.dart';

String _n(int n) => L10n.isEn ? '$n' : arabicDigits(n);

Future<(TasmeeHistory, List<Surah>)> _load() async =>
    (await TasmeeHistory.load(), await Quran.load());

Future<void> showTasmeeHistory(BuildContext context) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  isScrollControlled: true,
  builder: (sheet) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.75,
    ),
    child: Sheet(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
      child: Flexible(
        child: FutureBuilder<(TasmeeHistory, List<Surah>)>(
          future: _load(),
          builder: (_, snap) {
            if (!snap.hasData) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(color: SK.candle),
                ),
              );
            }
            final (h, all) = snap.data!;
            return _History(h: h, all: all, close: () => Navigator.pop(sheet));
          },
        ),
      ),
    ),
  ),
);

class _History extends StatelessWidget {
  const _History({required this.h, required this.all, required this.close});
  final TasmeeHistory h;
  final List<Surah> all;
  final VoidCallback close;

  String _name(int s) => all[s - 1].displayName;

  String _when(DateTime t) {
    final d = daysBetween(t, DateTime.now());
    if (d == 0) return L10n.tr('النهارده', 'Today');
    if (d == 1) return L10n.tr('امبارح', 'Yesterday');
    return L10n.isEn
        ? '${t.day}/${t.month}'
        : '${arabicDigits(t.day)}/${arabicDigits(t.month)}';
  }

  @override
  Widget build(BuildContext context) {
    final here = TasmeeLive.I.surah;
    final weak = h.weak.take(12).toList();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            L10n.tr('سجل التسميع', 'Tasmee history'),
            style: SK.t(16, w: FontWeight.w700, c: SK.candle),
          ),
          const SizedBox(height: 4),
          Text(
            L10n.tr(
              'محفوظ على جهازك، وفي نسختك الاحتياطية لو عملتها.',
              'Kept on this device, and in your backup if you make one.',
            ),
            style: SK.t(11.5, c: SK.text3),
          ),
          const SizedBox(height: 14),
          if (h.sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                L10n.tr(
                  'لسه مفيش تسميع متسجّل. دوس على آية واختار «سمّع».',
                  'No Tasmee yet. Tap an ayah and choose «Recite».',
                ),
                textAlign: TextAlign.center,
                style: SK.t(13, c: SK.text2, h: 1.5),
              ),
            )
          else ...[
            Row(
              children: [
                _stat(_n(h.streak()), L10n.tr('أيام ورا بعض', 'days in a row')),
                const SizedBox(width: 8),
                _stat(_n(h.sessions.length), L10n.tr('جلسة', 'sessions')),
                const SizedBox(width: 8),
                _stat(
                  L10n.isEn
                      ? '${h.averageAccuracy}%'
                      : '${arabicDigits(h.averageAccuracy)}٪',
                  L10n.tr('متوسط الدقة', 'average accuracy'),
                ),
              ],
            ),
            if (weak.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                L10n.tr('آيات محتاجة مراجعة', 'Ayat to review'),
                style: SK.t(13, w: FontWeight.w700, c: SK.pearl),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (s, a, m) in weak)
                    _chip(
                      '${_name(s)} ${_n(a)}${L10n.sep}${L10n.tr('${_n(m)} غلطة', '$m mistakes')}',
                      // only an ayah of the open surah can be recited here
                      here != null && here.n == s
                          ? () {
                              close();
                              TasmeeLive.I.begin(here, a, to: a);
                            }
                          : null,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            Text(
              L10n.tr('آخر الجلسات', 'Recent sessions'),
              style: SK.t(13, w: FontWeight.w700, c: SK.pearl),
            ),
            const SizedBox(height: 6),
            for (final e in h.sessions.take(15))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_name(e.surah)} ${_n(e.from)}${e.to == e.from ? '' : '–${_n(e.to)}'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SK.t(13, c: SK.pearl),
                      ),
                    ),
                    Text(
                      [
                        L10n.isEn
                            ? '${e.accuracy}%'
                            : '${arabicDigits(e.accuracy)}٪',
                        L10n.tr(
                          '${_n(e.mistakes)} غلطة',
                          '${e.mistakes} mistakes',
                        ),
                        _when(e.at),
                      ].join(L10n.sep),
                      style: SK.t(11.5, c: SK.text2),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _stat(String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: SK.surfaceSoft,
        border: Border.all(color: SK.glassBorder),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: SK.t(18, w: FontWeight.w700, c: SK.candle),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SK.t(10.5, c: SK.text2),
          ),
        ],
      ),
    ),
  );

  Widget _chip(String label, VoidCallback? onTap) => PressScale(
    scale: 0.96,
    onTap: onTap ?? () {},
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: onTap == null
            ? SK.surfaceSoft
            : SK.candle.withValues(alpha: 0.18),
        border: Border.all(
          color: onTap == null
              ? SK.glassBorder
              : SK.candle.withValues(alpha: 0.55),
        ),
      ),
      child: Text(
        label,
        style: SK.t(11.5, c: onTap == null ? SK.text2 : SK.candle),
      ),
    ),
  );
}
