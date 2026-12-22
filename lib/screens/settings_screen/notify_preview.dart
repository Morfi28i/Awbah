part of '../settings_screen.dart';

/// «جرّب الإشعارات»: fire any of AWBAH's notifications now, to see and hear exactly how it comes
/// (on the phone and on the watch).
/// «يوم في أوبة» — every AWBAH alert laid out as stops on one day's
/// timeline (T-37: replaces a grouped icon list). Tapping a stop sends that
/// alert right now, exactly as it will arrive on time, and lights its diamond.
class NotifyPreviewScreen extends StatefulWidget {
  const NotifyPreviewScreen({super.key});

  /// (id, when-of-day label, name, what it looks like, icon)
  static List<(String, String, String, String, String)> get stops => [
    (
      'chime',
      L10n.tr('أول ما تفتح أوبة', 'As AWBAH opens'),
      L10n.tr('بسملة على الفتح', 'Opening basmala'),
      L10n.tr(
        'بصوت المنشاوي، وبتسكت لو الموبايل صامت',
        'Al-Minshawi, quiet when the phone is silent',
      ),
      'sound',
    ),
    (
      'pre',
      L10n.tr('قبل الفجر بشوية', 'Shortly before Fajr'),
      L10n.tr('تنبيه قبل النداء', 'Before the call'),
      L10n.tr('سطر هادي يجهّزك للصلاة', 'A quiet line to get you ready'),
      'alarm',
    ),
    (
      'adhan',
      L10n.tr('وقت الصلاة', 'Prayer time'),
      L10n.tr('النداء', 'The call'),
      L10n.tr(
        'إشعار عائم بصوت المؤذن، واسحبه يسكت',
        'A floating call in the muezzin\'s voice; swipe to silence',
      ),
      'mihrab',
    ),
    (
      'tone',
      L10n.tr('وقت الصلاة', 'Prayer time'),
      L10n.tr('نغمة بدل النداء', 'A tone instead'),
      L10n.tr(
        'للصلوات اللي اخترت لها نغمة بس',
        'For prayers you set to a tone only',
      ),
      'bell',
    ),
    (
      'iqama',
      L10n.tr('بعد النداء', 'After the call'),
      L10n.tr('نداء الإقامة', 'The iqama'),
      L10n.tr(
        'بعد المدة اللي اخترتها، وفيه «صلّيتها»',
        'After the time you chose, with «Prayed it»',
      ),
      'check',
    ),
    (
      'morning',
      L10n.tr('بعد الشروق', 'After sunrise'),
      L10n.tr('أذكار الصباح', 'Morning adhkar'),
      L10n.tr(
        'الأذكار كلها جوّه الإشعار، وزرار «قريتها»',
        'All of them inside the alert, with «Read them»',
      ),
      'sun',
    ),
    (
      'kahf',
      L10n.tr('ضحى الجمعة', 'Friday morning'),
      L10n.tr('سورة الكهف', 'Surat Al-Kahf'),
      L10n.tr('قبل صلاة الجمعة', 'Before Jumu\'ah'),
      'quran',
    ),
    (
      'evening',
      L10n.tr('بعد العصر', 'After Asr'),
      L10n.tr('أذكار المساء', 'Evening adhkar'),
      L10n.tr(
        'الأذكار كلها جوّه الإشعار، وزرار «قريتها»',
        'All of them inside the alert, with «Read them»',
      ),
      'moon',
    ),
    (
      'wird',
      L10n.tr('بالليل', 'At night'),
      L10n.tr('وِرد الختمة', 'Khatma portion'),
      L10n.tr(
        'بس لو وِرد النهارده لسه ما خلصش',
        'Only if today\'s portion is still open',
      ),
      'book',
    ),
    (
      'occasion',
      L10n.tr('ليلة المناسبة', 'The night before'),
      L10n.tr('مناسبة جاية', 'An occasion ahead'),
      L10n.tr(
        'زي «بكرة عرفة، صيامه بيكفّر سنتين»',
        'Like «Arafah is tomorrow»',
      ),
      'star',
    ),
  ];

  @override
  State<NotifyPreviewScreen> createState() => _NotifyPreviewScreenState();
}

class _NotifyPreviewScreenState extends State<NotifyPreviewScreen> {
  final Set<String> _sent = {};

  Future<void> _send(String id, String name) async {
    Haptics.selectionClick();
    await Notify.preview(id);
    if (!mounted) return;
    setState(() => _sent.add(id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        duration: const Duration(seconds: 2),
        content: Text(
          L10n.tr('وصلك دلوقتي: $name', 'Sent now: $name'),
          style: SK.t(13),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stops = NotifyPreviewScreen.stops;
    return FeaturePage(
      title: L10n.tr('يوم في أوبة', 'A day with AWBAH'),
      image: 'assets/bg/fajr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            L10n.tr(
              'كل تنبيه في مكانه من اليوم. لمسة على أي محطة تبعتهولك دلوقتي، بشكله وصوته وأزراره، ولو الساعة متوصلة هيظهر عليها كمان.',
              'Every alert at its place in the day. Tap a stop and it arrives now, with its look, sound and buttons — and on your watch too if it\'s connected.',
            ),
            style: SK.t(13, c: SK.text2, h: 1.7),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < stops.length; i++)
            _stop(stops[i], first: i == 0, last: i == stops.length - 1),
        ],
      ),
    );
  }

  Widget _stop(
    (String, String, String, String, String) st, {
    required bool first,
    required bool last,
  }) {
    final (id, at, name, sub, icon) = st;
    final on = _sent.contains(id);
    return Semantics(
      button: true,
      label: name,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _send(id, name),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // the day's rail: hairline + a diamond per stop
              SizedBox(
                width: 34,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: first ? 30 : 0,
                      bottom: last ? null : 0,
                      height: last ? 30 : null,
                      child: Container(
                        width: 0.8,
                        color: SK.lilac.withValues(alpha: 0.3),
                      ),
                    ),
                    Positioned(
                      top: 20,
                      child: Transform.rotate(
                        angle: 0.785398,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: on ? SK.candle : SK.bg,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: on
                                  ? SK.candle
                                  : SK.lilac.withValues(alpha: 0.55),
                            ),
                            boxShadow: on
                                ? [
                                    BoxShadow(
                                      color: SK.candle.withValues(alpha: 0.5),
                                      blurRadius: 12,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Transform.rotate(
                            angle: -0.785398,
                            child: Center(
                              child: Ico(
                                icon,
                                size: 11,
                                color: on ? SK.ink : SK.lilacSoft,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(at, style: SK.t(11, c: SK.candle, ls: 0.4)),
                      const SizedBox(height: 2),
                      Text(name, style: SK.t(16, w: FontWeight.w600)),
                      Text(sub, style: SK.t(12, c: SK.text3, h: 1.5)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: Text(
                  on ? L10n.tr('وصل', 'Sent') : L10n.tr('ابعته', 'Send'),
                  style: SK
                      .t(12, c: on ? SK.candle : SK.lilacSoft)
                      .copyWith(
                        decoration: on ? null : TextDecoration.underline,
                        decorationColor: SK.lilac.withValues(alpha: 0.5),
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
