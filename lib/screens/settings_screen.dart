import 'package:audioplayers/audioplayers.dart' show AssetSource;
import 'package:material_ui/material_ui.dart';

import '../data/adhan_stop.dart';
import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/quran.dart' show typedNumber, uiDigits;
import '../data/salawat.dart';
import '../data/settings.dart';
import '../services/audio.dart';
import '../services/location.dart';
import '../services/muhasabah.dart';
import '../services/notify.dart';
import '../theme.dart';
import '../widgets/duration_picker.dart';
import '../widgets/mihrab_frame.dart';
import '../widgets/ico.dart';
import 'adhan_screen.dart';
import 'adhan_voices.dart';
import 'more.dart';
import 'onboarding.dart';
import 'side_dhikr_sheet.dart';
import '../services/haptics.dart';
import '../services/radio.dart';
import '../services/os.dart';
import '../services/updates.dart';
import '../services/web_notify.dart';
import '../widgets/sky_tile.dart';
import '../widgets/pro_list.dart';

part 'settings_screen/alerts.dart';
part 'settings_screen/calculation.dart';
part 'settings_screen/location.dart';
part 'settings_screen/notify_preview.dart';

Future<void> _apply() async {
  await Settings.I.save();
  try {
    await Notify.rescheduleAll();
  } catch (_) {}
}

Widget _group(List<Widget> rows) => LiquidGlassOptionGroup(children: rows);

Widget _label(String t, {Key? key}) => ProLabel(t, key: key);

Widget _switch(String title, String sub, bool v, ValueChanged<bool> on) =>
    MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: SK.t(15)),
                  if (sub.isNotEmpty) Text(sub, style: SK.t(11.5, c: SK.text3)),
                ],
              ),
            ),
            Switch(
              value: v,
              onChanged: (x) {
                Haptics.selectionClick();
                on(x);
              },
              activeTrackColor: SK.lilacDeep,
              activeThumbColor: Colors.white,
            ),
          ],
        ),
      ),
    );

Widget _seg(List<String> labels, int sel, ValueChanged<int> on) =>
    LiquidGlassSegment(
      labels: labels,
      selected: sel,
      height: 36,
      radius: 14,
      onChanged: (i) {
        Haptics.selectionClick();
        on(i);
      },
    );
