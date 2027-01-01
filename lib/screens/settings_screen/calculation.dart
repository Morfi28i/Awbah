part of '../settings_screen.dart';

class CalcSettings extends StatefulWidget {
  const CalcSettings({super.key});
  @override
  State<CalcSettings> createState() => _CalcSettingsState();
}

class _CalcSettingsState extends State<CalcSettings> {
  Widget _stepper(
    String title,
    double? v,
    double min,
    double max,
    void Function(double?) set,
  ) => SizedBox(
    height: 54,
    child: Row(
      children: [
        Expanded(child: Text(title, style: SK.t(14.5))),
        IconButton(
          tooltip: L10n.tr('تقليل', 'Decrease'),
          onPressed: () => setState(() {
            final n = ((v ?? (min + max) / 2) - 0.5);
            set(n < min ? null : n);
            _apply();
          }),
          icon: const Ico('minus', size: 16),
        ),
        SizedBox(
          width: 64,
          child: Text(
            v == null
                ? L10n.tr('الطريقة', 'Method')
                : '${v.toStringAsFixed(1)}°',
            textAlign: TextAlign.center,
            style: SK.t(14),
          ),
        ),
        IconButton(
          tooltip: L10n.tr('زيادة', 'Increase'),
          onPressed: () => setState(() {
            set(((v ?? (min + max) / 2) + 0.5).clamp(min, max));
            _apply();
          }),
          icon: Ico('plus', size: 16, color: SK.lilac),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final t = PrayerEngine.today().times;
    final zoneOffset = PrayerEngine.utcOffset();
    return FeaturePage(
      title: L10n.tr('ضبط المواقيت', 'Tune the times'),
      image: 'assets/bg/dhuhr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 22,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L10n.tr(
                    'مواقيت النهارده على ${s.city}',
                    'Today\'s times for ${L10n.city(s.city)}',
                  ),
                  style: SK.t(12, c: SK.lilac),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    for (final p in Prayer.values)
                      Text(
                        '${L10n.prayer(p)} ${fmtTime(t[p]!)}',
                        style: SK.t(12.5, c: SK.text2),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${s.lat.toStringAsFixed(4)}, ${s.lng.toStringAsFixed(4)} · ${L10n.tr('توقيت', 'time')} ${L10n.city(s.city)} UTC${zoneOffset.isNegative ? '-' : '+'}${zoneOffset.inHours.abs()}${zoneOffset.inMinutes % 60 == 0 ? '' : ':${two(zoneOffset.inMinutes.abs() % 60)}'}',
                  style: SK.t(11, c: SK.text3),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          GlassButton(
            L10n.tr(
              'طريقة بلدي المعتمدة، لوحدها',
              'Pick my country\'s official method automatically',
            ),
            onTap: () => setState(() {
              s.method = methodFor(s.lat, s.lng);
              s.automaticMethod = true;
              _apply();
            }),
          ),
          _label(L10n.tr('طريقة الحساب', 'Calculation method')),
          _group([
            for (final e in methods.entries)
              Semantics(
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() {
                    s.method = e.key;
                    s.automaticMethod = false;
                    _apply();
                  }),
                  child: SizedBox(
                    height: 52,
                    child: Row(
                      children: [
                        NicheSelect(s.method == e.key),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            methodLabel(e.key),
                            style: SK.t(
                              14.5,
                              w: s.method == e.key
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ]),
          _label(L10n.tr('العصر', 'Asr')),
          _seg(
            [
              L10n.tr('الجمهور (شافعي)', 'Majority (Shafi\'i)'),
              L10n.tr('حنفي', 'Hanafi'),
            ],
            s.hanafiAsr ? 1 : 0,
            (i) => setState(() {
              s.hanafiAsr = i == 1;
              _apply();
            }),
          ),
          _label(
            L10n.tr(
              'ظبّط كل صلاة بالدقيقة على مسجدك',
              'Manual minute adjustments (to match your mosque)',
            ),
          ),
          _group([
            for (final p in [
              Prayer.fajr,
              Prayer.sunrise,
              Prayer.dhuhr,
              Prayer.asr,
              Prayer.maghrib,
              Prayer.isha,
            ])
              SizedBox(
                height: 54,
                child: Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: Text(L10n.prayer(p), style: SK.t(15)),
                    ),
                    Text(fmtTime(t[p]!), style: SK.t(12.5, c: SK.text3)),
                    const Spacer(),
                    IconButton(
                      tooltip: L10n.tr('تقليل', 'Decrease'),
                      onPressed: () => setState(() {
                        s.offsets[p.name] = (s.offsets[p.name] ?? 0) - 1;
                        _apply();
                      }),
                      icon: const Ico('minus', size: 16),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${s.offsets[p.name] ?? 0}',
                        textAlign: TextAlign.center,
                        style: SK.t(15),
                      ),
                    ),
                    IconButton(
                      tooltip: L10n.tr('زيادة', 'Increase'),
                      onPressed: () => setState(() {
                        s.offsets[p.name] = (s.offsets[p.name] ?? 0) + 1;
                        _apply();
                      }),
                      icon: Ico('plus', size: 16, color: SK.lilac),
                    ),
                  ],
                ),
              ),
          ]),
          _label(
            L10n.tr(
              'التوقيت الصيفي (لو ساعة الموبايل مابتتغيّرش لوحدها)',
              'Daylight saving (if your phone\'s clock doesn\'t adjust itself)',
            ),
          ),
          _seg(
            [
              L10n.tr('-1 ساعة', '-1 h'),
              L10n.tr('تلقائي', 'Auto'),
              L10n.tr('+1 ساعة', '+1 h'),
            ],
            s.dstShift + 1,
            (i) => setState(() {
              s.dstShift = i - 1;
              _apply();
            }),
          ),
          _label(
            L10n.tr(
              'الحساب في البلاد البعيدة شمال وجنوب (فوق خط عرض 48)',
              'High-latitude method (above 48°)',
            ),
          ),
          _seg(
            [for (final k in highLatNames.keys) highLatLabel(k)],
            highLatNames.keys.toList().indexOf(s.highLat).clamp(0, 3),
            (i) => setState(() {
              s.highLat = highLatNames.keys.elementAt(i);
              _apply();
            }),
          ),
          _label(
            L10n.tr(
              'زوايا للمتخصصين (فاضية = زي الطريقة)',
              'Advanced angles (leave empty to follow the method)',
            ),
          ),
          _group([
            _stepper(
              L10n.tr('زاوية الفجر', 'Fajr angle'),
              s.fajrAngle,
              15,
              20,
              (v) => s.fajrAngle = v,
            ),
            _stepper(
              L10n.tr('زاوية العشاء', 'Isha angle'),
              s.ishaAngle,
              14,
              19,
              (v) => s.ishaAngle = v,
            ),
            SizedBox(
              height: 54,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      L10n.tr('العشاء بعد المغرب بـ', 'Isha after Maghrib by'),
                      style: SK.t(14.5),
                    ),
                  ),
                  IconButton(
                    tooltip: L10n.tr('تقليل', 'Decrease'),
                    onPressed: () => setState(() {
                      s.ishaInterval = (s.ishaInterval - 15).clamp(0, 150);
                      _apply();
                    }),
                    icon: const Ico('minus', size: 16),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      s.ishaInterval == 0
                          ? L10n.tr('بالزاوية', 'By angle')
                          : L10n.tr(
                              '${s.ishaInterval} د',
                              '${s.ishaInterval}m',
                            ),
                      textAlign: TextAlign.center,
                      style: SK.t(14),
                    ),
                  ),
                  IconButton(
                    tooltip: L10n.tr('زيادة', 'Increase'),
                    onPressed: () => setState(() {
                      s.ishaInterval = (s.ishaInterval + 15).clamp(0, 150);
                      _apply();
                    }),
                    icon: Ico('plus', size: 16, color: SK.lilac),
                  ),
                ],
              ),
            ),
            if (s.method == 'umm_al_qura')
              _switch(
                L10n.tr(
                  'في رمضان: العشاء ساعتين بعد المغرب',
                  'Ramadan Isha two hours after Maghrib',
                ),
                L10n.tr('أم القرى', 'Umm al-Qura'),
                s.ramadanIsha,
                (v) => setState(() {
                  s.ramadanIsha = v;
                  _apply();
                }),
              ),
          ]),
          _label(
            L10n.tr(
              'التاريخ الهجري: ${hijriLabel(DateTime.now(), adjust: s.hijriAdjust)}',
              'Hijri date: ${uiHijriLabel(DateTime.now(), adjust: s.hijriAdjust)}',
            ),
          ),
          _seg(
            ['-2', '-1', '0', '+1', '+2'],
            s.hijriAdjust + 2,
            (i) => setState(() {
              s.hijriAdjust = i - 2;
              _apply();
            }),
          ),
          const SizedBox(height: 16),
          GlassButton(
            L10n.tr(
              'رجّع إعدادات المواقيت زي الأول',
              'Reset prayer settings to default',
            ),
            onTap: () => setState(() {
              s.resetCalculation();
              _apply();
            }),
          ),
        ],
      ),
    );
  }
}
