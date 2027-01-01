import 'package:material_ui/material_ui.dart';

import '../data/adhkar_search.dart' show foldSearch;
import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/haptics.dart';
import '../theme.dart';
import '../widgets/google_sign_in_tile.dart';
import '../widgets/ico.dart';
import '../widgets/language_picker.dart';
import '../widgets/motion.dart';
import 'about.dart';
import 'adhan_voices.dart';
import 'customize.dart';
import 'features.dart' show shareApp;
import 'more.dart' show FeaturePage;
import 'profile.dart';
import 'quran_radio.dart';
import 'settings_screen.dart';
import '../widgets/pro_list.dart';

/// T-72 (2): every setting behind one door, in four groups, with a search
/// that finds a setting by name and opens the screen that holds it.
///
/// The screens themselves (alerts, customize, account…) stay as they are;
/// this is the one place that leads to them.
class SettingsHub extends StatefulWidget {
  const SettingsHub({super.key});
  @override
  State<SettingsHub> createState() => _SettingsHubState();
}

/// One setting the search can find.
class SettingEntry {
  const SettingEntry(
    this.group,
    this.icon,
    this.ar, {
    required this.titleEn,
    required this.words,
    required this.open,
    this.row = false,
  });

  /// 0 prayer · 1 reminders · 2 look · 3 your account · 4 the app
  final int group;
  final String icon;
  final String ar;
  final String titleEn;
  String get en => titleEn;

  /// other words people may type, Arabic and English
  final String words;

  /// the screen that holds it, or null for the ones on this screen
  final Widget Function()? open;

  /// shown as a row of its group (the others are found by the search)
  final bool row;

  String get title => L10n.tr(ar, en);

  String get _hay => foldSearch('$ar $en $title $words').toLowerCase();

  bool matches(String folded) {
    final h = _hay;
    return folded.split(' ').where((w) => w.isNotEmpty).every(h.contains);
  }
}

/// Every setting, in the order the groups show them.
List<SettingEntry> settingEntries() => [
  SettingEntry(
    0,
    'bell',
    'تنبيهات الصلاة',
    titleEn: 'Prayer alerts',
    words: 'الأذان تنبيه إشعار قبلها الإقامة تذكير adhan notification iqama reminder',
    open: () => const AlertsSettings(),
    row: true,
  ),
  SettingEntry(
    0,
    'sound',
    'أصوات المؤذنين والنغمات',
    titleEn: 'Muezzin voices & tones',
    words: 'مؤذن صوت نغمة رنة muezzin voice tone',
    open: () => const AdhanVoicesScreen(),
    row: true,
  ),
  SettingEntry(
    0,
    'sliders',
    'طريقة الحساب والمواقيت',
    titleEn: 'Calculation method & offsets',
    words: 'زاوية الفجر العصر حنفي تعديل دقائق مواقيت angle fajr asr hanafi minutes',
    open: () => const CalcSettings(),
    row: true,
  ),
  SettingEntry(
    0,
    'pin',
    'المدينة والموقع والإحداثيات',
    titleEn: 'City, location & coordinates',
    words: 'مكان مدينة بلد جي بي اس gps place city',
    open: () => const LocationSettings(),
    row: true,
  ),
  SettingEntry(
    0,
    'sound',
    'صوت الأذان',
    titleEn: 'Adhan sound',
    words: 'نغمة الاهتزاز vibration',
    open: () => const AlertsSettings(focus: 'adhan'),
  ),
  SettingEntry(
    0,
    'sound',
    'علو الأذان',
    titleEn: 'Adhan volume',
    words: 'صوت عالي واطي الصامت volume loud silent',
    open: () => const AlertsSettings(focus: 'volume'),
  ),
  SettingEntry(
    0,
    'bellOff',
    'تسكيت الأذان وهو شغال',
    titleEn: 'Silencing the adhan',
    words: 'كتم وقف زرار الصوت قلب الموبايل mute stop flip',
    open: () => const AlertsSettings(focus: 'silence'),
  ),
  SettingEntry(
    0,
    'moon',
    'أوقات الهدوء ومنع الإزعاج',
    titleEn: 'Quiet hours & Do Not Disturb',
    words: 'صامت عدم الإزعاج وقت الصلاة dnd silent',
    open: () => const AlertsSettings(focus: 'quiet'),
  ),
  SettingEntry(
    0,
    'info',
    'لو النداء مش بيوصلك',
    titleEn: 'If the call is not reaching you',
    words: 'مشكلة الإشعارات مش بتوصل البطارية problem battery not working',
    open: () => const AlertsSettings(focus: 'help'),
  ),
  SettingEntry(
    1,
    'beads',
    'ذكر على مدار اليوم',
    titleEn: 'Dhikr through the day',
    words: 'نسمة ذكر عائم فقاعة جنب الشاشة floating bubble side',
    open: () => const AlertsSettings(focus: 'dhikr'),
    row: true,
  ),
  SettingEntry(
    1,
    'heart',
    'الصلاة على النبي ﷺ',
    titleEn: 'Salawat on the Prophet ﷺ',
    words: 'صلوات صلي على النبي salawat',
    open: () => const AlertsSettings(focus: 'salawat'),
    row: true,
  ),
  SettingEntry(
    1,
    'sunrise',
    'تذكيرات الأذكار والمناسبات',
    titleEn: 'Adhkar & occasion reminders',
    words: 'أذكار الصباح المساء سورة الكهف الجمعة morning evening kahf friday',
    open: () => const AlertsSettings(focus: 'reminders'),
    row: true,
  ),
  SettingEntry(
    1,
    'radio',
    'راديو القرآن',
    titleEn: 'Qur’an radio',
    words: 'إذاعة مباشر لايف مؤقت النوم radio live station sleep timer',
    open: () => const QuranRadioScreen(),
  ),
  SettingEntry(
    2,
    'khushoo',
    'تخصيص الواجهة والخشوع والخطوط',
    titleEn: 'Look, Khushoo & typography',
    words: 'الألوان السماء الزجاج الخط حجم الخشوع الشريط كروت الرئيسية ثيم الويدجتس الأرقام كتم صامت هزاز عدم الإزعاج colors sky glass font size widgets theme digits khushoo mute silent vibrate dnd focus',
    open: () => const CustomizeScreen(),
    row: true,
  ),
  SettingEntry(
    2,
    'moon',
    'الوضع',
    titleEn: 'Theme',
    words: 'داكن فاتح ليلي نهاري dark light mode',
    open: null,
  ),
  SettingEntry(
    2,
    'translate',
    'اللغة',
    titleEn: 'Language',
    words: 'العربية الإنجليزية لغة english arabic',
    open: null,
  ),
  SettingEntry(
    3,
    'user',
    'الحساب والنسخ الاحتياطي',
    titleEn: 'Account & backup',
    words: 'جوجل درايف نسخة استرجاع الاسم الصورة الملف الشخصي google drive restore profile name',
    open: () => const ProfileScreen(),
    row: true,
  ),
  SettingEntry(
    4,
    'download',
    'التطبيق والتحديثات وقناة البيتا',
    titleEn: 'App audio & updates',
    words: 'تحديث إصدار بيتا نسخة جديدة update version beta',
    open: () => const AlertsSettings(focus: 'updates'),
  ),
  SettingEntry(
    4,
    'share',
    'مشاركة أوبة',
    titleEn: 'Share AWBAH',
    words: 'شارك ابعت share send',
    open: null,
    row: true,
  ),
  SettingEntry(
    4,
    'info',
    'عن أوبة والمصادر والتحديثات',
    titleEn: 'About AWBAH, sources & updates',
    words: 'المطور التواصل المصادر الإصدار developer contact sources version',
    open: () => const AboutScreen(),
    row: true,
  ),
];

class _SettingsHubState extends State<SettingsHub> {
  String q = '';
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  List<String> get _groups => [
    L10n.tr('الصلاة', 'Prayer'),
    L10n.tr('التذكيرات', 'Reminders'),
    L10n.tr('الشكل', 'Look'),
    L10n.tr('حسابك', 'Your account'),
    L10n.tr('التطبيق', 'The app'),
  ];

  /// The account first, the app itself last: the same order as «More».
  static const _order = [3, 0, 1, 2, 4];

  void _open(SettingEntry e) {
    if (e.open != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => e.open!()),
      ).then((_) => mounted ? setState(() {}) : null);
    } else if (e.en == 'Language') {
      pickLanguage(context);
    } else if (e.en == 'Share AWBAH') {
      shareApp();
    } else {
      // on this screen: clear the search to show it
      _field.clear();
      setState(() => q = '');
    }
  }

  Widget _row(SettingEntry e, {String? sub, String? value}) => ProRow(
    icon: e.icon,
    title: e.title,
    sub: sub,
    value: value,
    onTap: () => _open(e),
  );

  Widget _group(List<Widget> rows) => ProGroup(children: rows);

  Widget _label(String t) => ProLabel(t);

  /// a small segmented choice (theme, language), the same look as More's
  Widget _pills(
    String icon,
    String title,
    List<String> labels,
    int sel,
    ValueChanged<int> on,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ProIcon(icon),
            const SizedBox(width: 12),
            Text(title, style: SK.t(15)),
          ],
        ),
        const SizedBox(height: 8),
        Glass(
          radius: 999,
          padding: const EdgeInsets.all(3),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == sel,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Haptics.selectionClick();
                        setState(() => on(i));
                        Settings.I.save();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: i == sel
                              ? SK.lilac.withValues(alpha: 0.22)
                              : Colors.transparent,
                          border: Border.all(
                            color: i == sel
                                ? SK.lilac.withValues(alpha: 0.7)
                                : Colors.transparent,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SK.t(
                              12.5,
                              w: i == sel ? FontWeight.w600 : FontWeight.w400,
                              c: i == sel ? SK.pearl : SK.text3,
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
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final all = settingEntries();
    final folded = foldSearch(q).toLowerCase();
    final hits = folded.isEmpty
        ? const <SettingEntry>[]
        : all.where((e) => e.matches(folded)).toList();
    final subs = <String, String>{
      'Prayer alerts': L10n.tr(
        'الأذان · قبلها بكام · الإقامة',
        'Adhan · minutes before · iqama',
      ),
      'Muezzin voices & tones': s.voicesSummary,
      'Look, Khushoo & typography': L10n.tr(
        'الألوان · السماء · الكروت · الخط',
        'Colors · sky · cards · font',
      ),
      'Account & backup': L10n.tr(
        'Google · نسخة على الجهاز',
        'Google · on-device backup',
      ),
    };
    // short current values sit at the end of the row
    final values = <String, String>{
      'City, location & coordinates': L10n.city(s.city),
    };
    return FeaturePage(
      title: L10n.tr('الإعدادات', 'Settings'),
      image: 'assets/bg/profile.jpg',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Glass(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: TextField(
              controller: _field,
              onChanged: (v) => setState(() => q = v.trim()),
              style: SK.t(14.5),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                prefixIcon: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Ico('search', size: 17, color: SK.text3),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 24),
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(
                        tooltip: L10n.tr('مسح البحث', 'Clear search'),
                        onPressed: () {
                          _field.clear();
                          setState(() => q = '');
                        },
                        icon: Ico('close', size: 15, color: SK.text3),
                      ),
                hintText: L10n.tr(
                  'دوّر في الإعدادات… «الأذان»، «الخط»',
                  'Search settings… “adhan”, “font”',
                ),
                hintStyle: SK.t(14, c: SK.text3),
              ),
            ),
          ),
          if (folded.isEmpty)
            const GoogleSignInTile(padding: EdgeInsets.only(top: 12)),
          if (folded.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (hits.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  L10n.tr(
                    'مفيش إعداد بالاسم ده — جرّب كلمة تانية',
                    'No setting by that name — try another word',
                  ),
                  textAlign: TextAlign.center,
                  style: SK.t(13.5, c: SK.text3),
                ),
              )
            else
              _group([for (final e in hits) _row(e, sub: _groups[e.group])]),
          ] else
            for (final g in _order) ...[
              _label(_groups[g]),
              MotionReveal(
                index: g,
                child: _group([
                  if (g == 2) ...[
                    _pills(
                      'moon',
                      L10n.tr('الوضع', 'Theme'),
                      [
                        L10n.tr('زي الجهاز', 'System'),
                        L10n.tr('داكن', 'Dark'),
                        L10n.tr('فاتح', 'Light'),
                      ],
                      const ['system', 'dark', 'light'].indexOf(s.themeMode),
                      (i) => s.themeMode = const ['system', 'dark', 'light'][i],
                    ),
                    // T-74: the language as a row (opens the sheet)
                    _row(
                      all.firstWhere((e) => e.en == 'Language'),
                      value: currentLanguageLabel(),
                    ),
                  ],
                  for (final e in all.where((e) => e.group == g && e.row))
                    _row(e, sub: subs[e.en], value: values[e.en]),
                ]),
              ),
            ],
        ],
      ),
    );
  }
}
