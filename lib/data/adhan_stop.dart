// T-58: the owner's own ways to silence the adhan while it plays. One list, used by
// the Alerts screen and the Customize hub (AGENTS.md §9), so both stay in sync.
import 'l10n.dart';
import 'settings.dart';

class AdhanStopWay {
  final String icon;
  final String Function() title;
  final String Function() hint;
  final bool Function(Settings) get;
  final void Function(Settings, bool) set;
  const AdhanStopWay(this.icon, this.title, this.hint, this.get, this.set);
}

final adhanStopWays = <AdhanStopWay>[
  AdhanStopWay(
    'sound',
    () => L10n.tr('زرار الصوت', 'Volume key'),
    () => L10n.tr(
      'أي زرار صوت (فوق أو تحت) يسكّت الأذان، حتى والشاشة مقفولة',
      'Either volume key silences the adhan, even with the screen off',
    ),
    (s) => s.adhanStopVolume,
    (s, v) => s.adhanStopVolume = v,
  ),
  AdhanStopWay(
    'moon',
    () => L10n.tr('زرار القفل', 'Power button'),
    () => L10n.tr(
      'ضغطة سريعة على زرار القفل تسكّته',
      'A quick press of the power button silences it',
    ),
    (s) => s.adhanStopPower,
    (s, v) => s.adhanStopPower = v,
  ),
  AdhanStopWay(
    'loop',
    () => L10n.tr('اقلب الموبايل على وشّه', 'Turn the phone face down'),
    () => L10n.tr(
      'اقلبه على الترابيزة والأذان يسكت',
      'Flip it onto the table and the adhan stops',
    ),
    (s) => s.adhanStopFlip,
    (s, v) => s.adhanStopFlip = v,
  ),
  AdhanStopWay(
    'bell',
    () => L10n.tr('هزّ الموبايل', 'Shake the phone'),
    () => L10n.tr('هزّة قوية ٣ مرات ورا بعض', 'Three firm shakes in a row'),
    (s) => s.adhanStopShake,
    (s, v) => s.adhanStopShake = v,
  ),
];

/// Where the extra ways work: on iPhone and in the browser the adhan is a notification
/// sound and no app may catch the keys or sensors, so the notification is the way there.
String adhanStopNote(bool android) => android
    ? L10n.tr(
        'وكمان: سحب الإشعار أو «سكّت النداء» بيسكّتوه دايماً',
        'Also: swiping the notification or «Silence» always stops it',
      )
    : L10n.tr(
        'على أندرويد بس: على الأيفون والمتصفح الأذان صوت إشعار، وبيسكت من الإشعار نفسه أو زرار الصوت/الصامت في الأيفون',
        'Android only: on iPhone and in the browser the adhan is a notification sound; silence it from the notification itself or the iPhone volume / silent switch',
      );
