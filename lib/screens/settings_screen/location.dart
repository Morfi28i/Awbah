part of '../settings_screen.dart';

class LocationSettings extends StatefulWidget {
  const LocationSettings({super.key});
  @override
  State<LocationSettings> createState() => _LocationSettingsState();
}

class _LocationSettingsState extends State<LocationSettings> {
  String? msg;
  bool choosingCity = false;
  final lat = TextEditingController(), lng = TextEditingController();

  @override
  void initState() {
    super.initState();
    lat.text = Settings.I.lat.toStringAsFixed(4);
    lng.text = Settings.I.lng.toStringAsFixed(4);
  }

  @override
  void dispose() {
    lat.dispose();
    lng.dispose();
    super.dispose();
  }

  bool manualOpen = false;

  Future<void> _locate() async {
    final e = await Loc.detect();
    await Notify.rescheduleAll();
    if (!mounted) return;
    lat.text = Settings.I.lat.toStringAsFixed(4);
    lng.text = Settings.I.lng.toStringAsFixed(4);
    setState(() => msg = e ?? L10n.tr('الموقع اتحدّث', 'Location updated'));
  }

  Future<void> _chooseCity() async {
    if (choosingCity) return;
    final c = await pickCity(context);
    if (c == null || !mounted) return;
    setState(() => choosingCity = true);
    try {
      await Loc.setCity(c);
      lat.text = c.lat.toStringAsFixed(4);
      lng.text = c.lng.toStringAsFixed(4);
      try {
        await Notify.rescheduleAll();
      } catch (_) {
        // A notification scheduling issue must not undo city selection.
      }
      if (mounted) {
        setState(
          () => msg = L10n.tr(
            'تم اختيار ${c.name} وحساب مواقيتها حسب موقعها وإعداداتك',
            '${L10n.city(c.name)} chosen; its times follow its location and your settings',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => msg = L10n.tr(
            'تعذر حفظ المدينة، حاول مرة تانية',
            'Couldn\'t save the city, please try again',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => choosingCity = false);
    }
  }

  Future<void> _saveCoords() async {
    final s = Settings.I;
    final a = typedNumber(lat.text, decimalComma: true),
        b = typedNumber(lng.text, decimalComma: true);
    if (a == null || b == null || a.abs() > 90 || b.abs() > 180) {
      setState(
        () => msg = L10n.tr(
          'الإحداثيات دي مش مظبوطة',
          'Those coordinates aren\'t valid',
        ),
      );
      return;
    }
    s.lat = a;
    s.lng = b;
    s.city = L10n.tr('إحداثيات يدوي', 'Manual coordinates');
    s.manualLocation = true;
    s.timeZoneId = null;
    if (s.automaticMethod) s.method = methodFor(a, b);
    await _apply();
    if (!mounted) return;
    setState(
      () => msg = L10n.tr(
        'تم حفظ الإحداثيات وإعادة حساب المواقيت على توقيت الجهاز',
        'Coordinates saved; times recalculated on the device\'s time zone',
      ),
    );
  }

  /// «30.044° ش» — the number stays an LTR run, the hemisphere letter after it.
  Widget _deg(double v, bool isLat) {
    final h = isLat
        ? (v >= 0 ? L10n.tr('ش', 'N') : L10n.tr('ج', 'S'))
        : (v >= 0 ? L10n.tr('ق', 'E') : L10n.tr('غ', 'W'));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${v.abs().toStringAsFixed(3)}°',
          textDirection: TextDirection.ltr,
          style: SK.t(12, c: SK.text3),
        ),
        const SizedBox(width: 3),
        Text(h, style: SK.t(12, c: SK.lilacSoft)),
      ],
    );
  }

  Widget _way(
    String icon,
    String title,
    String sub,
    VoidCallback onTap, {
    bool lead = false,
  }) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Haptics.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
        child: Row(
          children: [
            Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: lead ? SK.candle : Colors.transparent,
                  border: Border.all(
                    color: lead ? SK.candle : SK.lilac.withValues(alpha: 0.5),
                  ),
                ),
                child: Transform.rotate(
                  angle: -0.785398,
                  child: Center(
                    child: Ico(
                      icon,
                      size: 15,
                      color: lead ? SK.ink : SK.lilacSoft,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SK.t(15.5, w: FontWeight.w600)),
                  Text(sub, style: SK.t(12, c: SK.text3)),
                ],
              ),
            ),
            Ico('back', size: 14, color: SK.text3),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    InputDecoration dec(String l) => InputDecoration(
      labelText: l,
      labelStyle: SK.t(12, c: SK.text3),
      isDense: true,
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: SK.lilac.withValues(alpha: 0.35)),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: SK.candle, width: 1.4),
      ),
    );
    final hair = Container(
      height: 0.7,
      margin: const EdgeInsetsDirectional.only(start: 50),
      color: SK.sep,
    );
    return FeaturePage(
      title: L10n.tr('مكانك', 'Your place'),
      image: 'assets/bg/fajr.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // T-37: the place lives inside a mihrab — city, then its bearings.
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 172),
            child: CustomPaint(
              painter: const MihrabPainter(rise: 34),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 18),
                child: Column(
                  children: [
                    Ico('pin', size: 22, color: SK.candle),
                    const SizedBox(height: 8),
                    Text(
                      L10n.city(s.city),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SK.t(26, w: FontWeight.w300),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _deg(s.lat, true),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text('◆', style: SK.t(8, c: SK.candle)),
                        ),
                        _deg(s.lng, false),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.manualLocation
                          ? L10n.tr('محدّد بإيدك', 'Set by hand')
                          : L10n.tr(
                              'المواقيت والقبلة محسوبين من هنا',
                              'Times and qibla are reckoned from here',
                            ),
                      textAlign: TextAlign.center,
                      style: SK.t(11.5, c: SK.lilacSoft),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (msg != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                msg!,
                textAlign: TextAlign.center,
                style: SK.t(13, c: SK.candle),
              ),
            ),
          const SizedBox(height: 10),
          _way(
            'pin',
            L10n.tr('خلّي الموبايل يلاقيني', 'Let the phone find me'),
            L10n.tr(
              'بالـGPS، مرة واحدة ومش بيتبعك',
              'Via GPS, once — no tracking',
            ),
            _locate,
            lead: true,
          ),
          hair,
          _way(
            'search',
            choosingCity
                ? L10n.tr('بنحفظ المدينة…', 'Saving the city…')
                : L10n.tr('دوّر على مدينتك', 'Find your city'),
            L10n.tr('من غير ما تفتح اللوكيشن', 'Without turning location on'),
            _chooseCity,
          ),
          hair,
          _way(
            'sliders',
            L10n.tr('عندك الإحداثيات بالظبط؟', 'Know the exact coordinates?'),
            L10n.tr('اكتبها بإيدك', 'Type them in'),
            () => setState(() => manualOpen = !manualOpen),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: !manualOpen
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(50, 0, 4, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: lat,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                style: SK.t(15),
                                decoration: dec(
                                  L10n.tr('خط العرض', 'Latitude'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: TextField(
                                controller: lng,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                style: SK.t(15),
                                decoration: dec(
                                  L10n.tr('خط الطول', 'Longitude'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            onPressed: _saveCoords,
                            icon: Ico('check', size: 14, color: SK.candle),
                            label: Text(
                              L10n.tr(
                                'احفظ واحسب المواقيت',
                                'Save & recalculate',
                              ),
                              style: SK.t(
                                13.5,
                                w: FontWeight.w600,
                                c: SK.candle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
