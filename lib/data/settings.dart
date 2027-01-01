import 'dart:convert';
import 'dart:math' show max;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/achievements.dart';
import 'days.dart';
import 'l10n.dart';
import 'latin_names.dart';

/// The five obligatory prayers, plus sunrise for display only.
enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

const prayerNames = {
  Prayer.fajr: 'الفجر',
  Prayer.sunrise: 'الشروق',
  Prayer.dhuhr: 'الظهر',
  Prayer.asr: 'العصر',
  Prayer.maghrib: 'المغرب',
  Prayer.isha: 'العشاء',
};

/// How a prayer alerts: 0 silent, 1 notification tone, 2 short adhan (takbir), 3 full adhan.
const alertModeNames = ['صامت', 'تنبيه', 'أذان قصير', 'أذان كامل'];

class PrayerAlert {
  PrayerAlert({
    this.mode = 3,
    this.preMinutes = 0,
    this.iqama = false,
    this.iqamaAfter = 15,
    this.voice,
  });
  int mode;
  int preMinutes;
  bool iqama;
  int iqamaAfter;
  String? voice; // this prayer's own adhan voice; null = the shared one (fajrVoice for Fajr, adhanVoice for the rest)

  Map<String, dynamic> toJson() => {
    'mode': mode,
    'pre': preMinutes,
    'iq': iqama,
    'iqa': iqamaAfter,
    if (voice != null) 'v': voice,
  };
  factory PrayerAlert.fromJson(Map<String, dynamic> j) => PrayerAlert(
    mode: j['mode'] ?? 3,
    // T-48: custom durations, clamped (a crafted backup can't break loading)
    preMinutes: j['pre'] is num ? (j['pre'] as num).toInt().clamp(0, 120) : 0,
    iqama: j['iq'] == true,
    iqamaAfter: j['iqa'] is num ? (j['iqa'] as num).toInt().clamp(1, 90) : 15,
    voice: j['v'],
  );
}

/// A voice the user added: downloaded from the catalog or picked from the phone's files.
/// Recording number after a voice name: «العفاسي · ٣» read as «٣٠» (the
/// middle dot looks like the Arabic zero), so it is written «العفاسي (٣)».
/// Also renames titles saved by older builds.
String voiceTake(String title) =>
    title.replaceAllMapped(RegExp(r' · ([٠-٩0-9]+)$'), (m) => ' (${m[1]})');

class CustomVoice {
  CustomVoice(this.id, this.title, this.path, {this.fajr = false});
  final String id;
  final String title;
  final String path; // absolute file path inside the app's storage
  final bool fajr;
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'path': path,
    'fajr': fajr,
  };
  factory CustomVoice.fromJson(Map<String, dynamic> j) =>
      CustomVoice(j['id'], j['title'], j['path'], fajr: j['fajr'] ?? false);
}

/// All user settings, persisted as one JSON blob.
class Settings extends ChangeNotifier {
  Settings._();
  static final Settings I = Settings._();
  static const _key = 'sakina.settings.v1';

  // onboarding / profile
  bool onboarded = false;

  /// T-45: the welcome + optional-account page was shown once (older users who
  /// skipped it see it once after updating, like Sakina's account pitch).
  bool accountPitched = false;
  String name = '';
  int streak = 0;
  String streakDay = '';
  int totalPrayed = 0;

  // location
  String city = 'القاهرة';
  double lat = 30.0444;
  double lng = 31.2357;
  bool manualLocation = false;
  String? timeZoneId;

  // calculation
  String method = 'egyptian';
  bool automaticMethod = true;
  bool hanafiAsr = false;
  Map<String, int> offsets = {for (final p in Prayer.values) p.name: 0};
  int hijriAdjust = 0;
  String highLat = 'auto'; // auto | middle | seventh | twilight
  double? fajrAngle; // null = the method's own angle
  double? ishaAngle;
  int ishaInterval =
      0; // minutes after maghrib (Umm al-Qura style); 0 = use the angle
  bool ramadanIsha = true; // Umm al-Qura: +30 min in Ramadan
  int dstShift = 0; // manual summer-time hour shift on top of the device clock

  // alerts
  Map<String, PrayerAlert> alerts = {
    for (final p in [
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    ])
      p.name: PrayerAlert(mode: 3),
  };
  String adhanVoice = 'adhan_jazi';
  String fajrVoice = 'fajr_jazi';
  bool vibrate = true;
  // T-27.3: the short alerts (before the adhan, iqama, «tone» mode):
  // 'system' = the phone's own sound, 'bell' = AWBAH's bell, 'chime' = dawn chime
  String alertTone = 'system';
  double adhanVolume = 0.8; // AWBAH's own adhan volume (0..1); -1 = follow the phone's alarm volume
  bool adhanLoud =
      true; // the adhan sounds even in silent mode and Do Not Disturb
  // T-58: ways to silence the adhan while it plays (Android: AdhanService.armStopTriggers)
  bool adhanStopVolume = true; // a volume key
  bool adhanStopPower = true; // a quick press of the power button
  bool adhanStopFlip = true; // turn the phone face down
  bool adhanStopShake = false; // shake the phone
  int adhanStream =
      0; // 0 alarm, 1 notification, 2 media (AlMosaly's "sound pattern")
  bool morningReminder = true;
  bool eveningReminder = true;
  bool kahfReminder = true;
  bool wirdReminder = true; // the khatma's daily wird, if a plan is running
  bool occasionReminder = true; // Arafah, Ashura, Ramadan, the white days…
  bool eclipseReminder =
      true; // a day before a solar / lunar eclipse visible from this city
  bool feastNotes = true; // T-111: feasts of the non-Muslims around
  bool nightReminder = false; // T-79: as the last third of the night begins
  int reflectEvery = 30; // T-86: minutes between «محاسبة النفس» reminders after Isha, until it is done
  bool fridayHour = true; // the last hour of Friday, before maghrib
  int dhikrEvery = 30; // T-11: minutes between short dhikr reminders (0 = off) — on by default (T-28)
  bool dhikrFloat = true; // T-11/T-28 (Android): side-screen «نسمة ذكر» capsule instead of a notification — default on, user can turn it off
  // T-39: «نسمة ذكر» look — defaults reproduce the original capsule exactly
  int sideEvery = 0; // minutes between capsules; 0 = same as dhikrEvery

  static const dhikrIntervals = [0, 1, 2, 5, 10, 15, 30, 60, 120];
  int get effectiveDhikrEvery => sideEvery > 0 ? sideEvery : dhikrEvery;
  void setSyncedDhikrEvery(int minutes) {
    dhikrEvery = minutes;
    sideEvery = 0;
  }

  // T-42: the separate «الصلاة على النبي ﷺ» reminder with its own voice
  int salawatEvery = 60; // minutes between reminders; 0 = off
  int salawatFrom = 8 * 60; // active window start, minutes after midnight
  int salawatTo = 22 * 60; // active window end (also capped by quiet hours)
  bool salawatFriday = true; // twice as often on Friday
  String salawatSound =
      'voice'; // 'voice' = «صلّ على النبي», 'system', 'silent'
  // T-75: the live Qur'an radio
  Set<String> radioFavs = {};
  String radioLast = '';
  double radioVolume = 1.0;
  bool radioAfterAdhan = true; // comes back by itself after the adhan
  bool radioAutoplay = false; // the last station plays when the radio opens

  static const salawatIntervals = [0, 1, 2, 5, 10, 15, 30, 60, 120, 180, 240];

  /// T-48: any custom interval the user types is kept inside this range (minutes).
  static const maxEvery = 24 * 60;
  static int everyFrom(Object? v, int fallback) =>
      v is num ? v.toInt().clamp(0, maxEvery) : fallback;
  static const salawatSounds = ['voice', 'system', 'silent'];
  int sideSecs = 0; // 0 = auto (reading pace), else fixed seconds 3–30
  String sideFont = 'ThmanyahSans';
  double sideSize = 14.5; // sp, 12–22
  bool sideLeft = false; // which screen edge (default right)
  double sidePos =
      0.30; // vertical position as a fraction of the screen, 0.08–0.80
  double sideOpacity = 0.95; // capsule opacity 0.6–1
  int sideLines = 2; // max lines 1–4
  int quietFrom =
      23 *
      60; // minutes after midnight; nothing but the adhan from here until Fajr
  static const String _envAppVersion = String.fromEnvironment(
    'AWBAH_APP_VERSION',
  );
  static bool get isBetaBuild => _envAppVersion.contains('-beta');

  int dailyCap = 6; // reminders a day at most (the adhan is never counted)
  bool quietDuringPrayer =
      false; // auto-silent / vibrate after each adhan and restore afterwards
  int quietPrayerMode = 0; // 0 silent, 1 vibrate
  // T-57: the same limits are enforced natively (AdhanService.kt QUIET_*), checked by test/quiet_prayer_test.dart
  static const quietAfterMin = 0, quietAfterMax = 60;
  static const quietDurMin = 5, quietDurMax = 240;
  int quietPrayerAfter = 5; // minutes after adhan to enter quiet mode
  int quietPrayerDuration = 20; // minutes to stay quiet before restoring
  bool checkUpdates = true; // ask GitHub releases at most twice a day
  String updateChannel = isBetaBuild ? 'beta' : 'stable'; // stable | beta
  bool updateChannelManual = false;
  int lastUpdateCheck = 0; // epoch ms
  String dismissedVersion = '';
  bool openChime = true; // a soft chime when the app opens
  Map<String, String> adhkarDone =
      {}; // 'morning' / 'evening' → the day they were read
  String muteUntil = ''; // ISO time; adhan alerts are silent until then
  bool ongoingNext =
      false; // persistent notification with the countdown to the next prayer
  List<CustomVoice> customVoices = [];

  // reading & appearance
  String reciter = 'mishary-alafasy/r1';
  String quranFont = 'Hafs'; // Mushaf/read fonts: Hafs, AmiriQuran, UthmanTN, Naskh, KA Hand Swash, Thmanyah
  bool quranMushafMode = true; // default: printed Mushaf page order (604 pages)
  String quranPaperTheme = 'auto'; // auto | cream | night | sage | sepia
  double quranLineHeight = 2.05; // 1.78 | 2.05 | 2.35
  List<String> customTasbih = []; // user-added custom tasbih phrases
  String themeMode = 'system'; // system | dark | light
  // ── Customization hub ──
  String accent = 'sage'; // sage | emerald | sky | sand | mono
  String skyStyle = 'living'; // living | calm | oled
  int glassLevel =
      2; // 2 full Liquid Glass · 1 balanced · 0 battery saver (no live blur)
  double uiScale = 1.0; // 0.9 .. 1.25 on top of the phone's own text size
  int startTab = 0; // tab the app opens on (0 Today · 1 Qur’an · 2 Adhkar · 3 Ask · 4 More)
  bool dockLabels = true; // labels under the dock icons
  int widgetTheme =
      0; // home-screen widgets: 0 OLED · 1 Crystal · 2 Clear · 3 Sky
  bool reduceMotion =
      false; // calmer UI: no sky drift / shimmer / big transitions
  bool autoKhushoo = false; // automatically enter distraction-free Khushoo mode in Qur'an, Adhkar, Tasbih

  // T-67: Khushoo for the whole phone (Android). Nothing changes on the device
  // until the user picks it.
  int khushooRinger = 0; // 0 unchanged · 1 vibrate · 2 silent
  bool khushooDnd = false; // AWBAH's own «Do not disturb» rule
  bool khushooCalls = true; // repeat callers + starred contacts still ring
  int khushooMinutes = 0; // 0 = until I leave (3 h safety), else 5..240
  bool khushooHold = true; // AWBAH's own reminders wait until it ends
  static const khushooMin = 5, khushooMax = 240, khushooSafety = 180;
  String digits = 'auto'; // auto | arabic (٠١٢) | latin (012)
  bool haptics = true; // gentle vibration on taps and counters
  static const todayCards = [
    'date',
    'prayers',
    'night',
    'context',
    'features',
    'log', // T-48: «سجلّ العبادات والإنجازات» on the home screen
    'ayah',
  ];
  List<String> todayOrder = List.of(
    todayCards,
  ); // order of the cards under the hero on Today
  Set<String> todayHidden =
      {}; // T-10: Today cards the user switched off in Customize
  String showcaseSeen = ''; // app version whose full feature tour was seen
  String lastSeenVersion = ''; // last app version opened (drives «what's new»)
  String appLocale = 'system'; // system | ar | en
  String muezzinSort = 'famous'; // famous | alpha
  String reciterSort = 'famous'; // famous | alpha
  double dhikrSize = 24;
  String dhikrFont = 'ThmanyahSans'; // adhkar reading font (user choice)

  // worship tracking
  Map<String, bool> prayedToday = {};
  String prayedDay = '';

  /// T-60: the prayers marked on earlier days ('2026-12-15' → ['fajr', …]), so going back a day
  /// on the Today screen shows what was prayed. Kept for [prayedLogDays] days, backed up with the rest.
  Map<String, List<String>> prayedLog = {};
  static const prayedLogDays = 400;
  bool prayedLogSeeded = false;
  static final _dayRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static const _fard = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  /// Whether [prayer] was marked prayed on [day] (today reads the live marks).
  bool prayedOn(String day, String prayer) => day == prayedDay
      ? (prayedToday[prayer] ?? false)
      : (prayedLog[day]?.contains(prayer) ?? false);

  /// Only well-formed days and the five prayers survive (a crafted backup can't inject anything else).
  static Map<String, List<String>> _cleanLog(Object? raw) {
    final out = <String, List<String>>{};
    if (raw is! Map) return out;
    for (final e in raw.entries) {
      final k = e.key;
      final v = e.value;
      if (k is! String || !_dayRe.hasMatch(k) || v is! List) continue;
      final ps = _fard.where(v.contains).toList();
      if (ps.isNotEmpty) out[k] = ps;
    }
    return _trimLog(out);
  }

  /// T-104: when each prayer was marked ('2026-12-29:asr' → epoch ms), for the
  /// last two days: one marked inside its own time was prayed on time.
  Map<String, int> prayedAt = {};
  DateTime? prayedTime(String day, String prayer) =>
      switch (prayedAt['$day:$prayer']) {
        final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
        _ => null,
      };

  /// T-104: the misbaha today: 'all', and what is known by its words.
  String saidDay = '';
  Map<String, int> said = {};
  int saidToday([String what = 'all']) =>
      saidDay == dayKey() ? said[what] ?? 0 : 0;

  /// Told when the day's record grows: 'morning', 'evening', 'tasbih' (a
  /// hundred). Set by DayLog.
  static void Function(String what)? onDone;

  /// Counts [n] on the misbaha; the caller saves.
  void countTasbih(int n, {String phrase = ''}) {
    tasbihTotal += n;
    if (saidDay != dayKey()) {
      saidDay = dayKey();
      said = {};
    }
    final before = said['all'] ?? 0;
    said['all'] = before + n;
    final words = phrase.replaceAll(RegExp('[\u064B-\u0652\u0670]'), '');
    final what = RegExp('[اأ]ستغفر').hasMatch(words)
        ? 'istighfar'
        : RegExp(r'صل(ي)? (وسلم )?على').hasMatch(words)
        ? 'salawat'
        : null;
    if (what != null) said[what] = (said[what] ?? 0) + n;
    if (before < 100 && before + n >= 100) onDone?.call('tasbih');
  }

  static Map<String, List<String>> _trimLog(Map<String, List<String>> log) {
    if (log.length <= prayedLogDays) return log;
    final keys = log.keys.toList()..sort();
    for (final k in keys.take(keys.length - prayedLogDays)) {
      log.remove(k);
    }
    return log;
  }

  /// One-time recovery of the days marked before the log existed (from the activity feed).
  void seedPrayedLog(Iterable<(String day, String prayer)> marks) {
    if (prayedLogSeeded) return;
    prayedLogSeeded = true;
    for (final (day, prayer) in marks) {
      if (day == prayedDay ||
          !_dayRe.hasMatch(day) ||
          !_fard.contains(prayer)) {
        continue;
      }
      final list = prayedLog.putIfAbsent(day, () => []);
      if (!list.contains(prayer)) list.add(prayer);
    }
    for (final l in prayedLog.values) {
      l.sort((a, b) => _fard.indexOf(a).compareTo(_fard.indexOf(b)));
    }
    _trimLog(prayedLog);
    save();
  }

  List<int> qada = [0, 0, 0, 0, 0];
  int tasbihTotal = 0;
  Set<String> favourites = {'أذكار الصباح'};
  Set<String> ayahBookmarks = {}; // "surah:ayah"

  late SharedPreferences _sp;

  DateTime? get muteUntilTime =>
      muteUntil.isEmpty ? null : DateTime.tryParse(muteUntil);
  bool get muted => (muteUntilTime?.isAfter(DateTime.now())) ?? false;

  /// The shared voice a prayer falls back to when it has none of its own.
  String sharedVoiceFor(Prayer p) => p == Prayer.fajr ? fajrVoice : adhanVoice;

  /// The adhan voice of one prayer: its own if set (and still available), else the shared one.
  String voiceFor(Prayer p) {
    final own = alerts[p.name]?.voice;
    if (own != null && voiceAvailable(own)) return own;
    return sharedVoiceFor(p);
  }

  /// Whether [p] has a voice of its own, different from the shared one.
  bool hasOwnVoice(Prayer p) {
    final own = alerts[p.name]?.voice;
    return own != null && voiceAvailable(own) && own != sharedVoiceFor(p);
  }

  bool voiceAvailable(String id) =>
      voices.any((v) => v.id == id) || customVoices.any((v) => v.id == id);

  /// After a voice is deleted: anything that pointed at it goes back to the defaults.
  void forgetVoice(String id) {
    if (adhanVoice == id) adhanVoice = 'adhan_jazi';
    if (fajrVoice == id) fajrVoice = 'fajr_jazi';
    for (final a in alerts.values) {
      if (a.voice == id) a.voice = null;
    }
  }

  /// Short label for settings/profile tiles: the default voice, plus how many prayers have their own.
  String get voicesSummary {
    final own = [
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    ].where(hasOwnVoice).length;
    if (own == 0) return voiceTitle(adhanVoice);
    return '${voiceTitle(adhanVoice)} · +$own';
  }

  Future<void> load() async {
    _sp = await SharedPreferences.getInstance();
    final raw = _sp.getString(_key);
    if (raw == null) return;
    var migratedCityTimeZone = false;
    try {
      final j = _sound(jsonDecode(raw) as Map<String, dynamic>);
      onboarded = j['onboarded'] ?? false;
      accountPitched = j['pitched'] == true;
      name = j['name'] ?? '';
      streak = j['streak'] ?? 0;
      streakDay = j['streakDay'] ?? '';
      totalPrayed = j['totalPrayed'] ?? 0;
      city = j['city'] ?? city;
      lat = (j['lat'] ?? lat).toDouble();
      lng = (j['lng'] ?? lng).toDouble();
      manualLocation = j['manual'] ?? false;
      timeZoneId = j['timeZoneId'] as String?;
      if (timeZoneId == null && manualLocation) {
        for (final c in cities) {
          if (c.name == city) {
            timeZoneId = c.timeZoneId;
            migratedCityTimeZone = true;
            break;
          }
        }
      }
      method = j['method'] ?? method;
      automaticMethod = j['autoMethod'] ?? (method == methodFor(lat, lng));
      hanafiAsr = j['hanafi'] ?? false;
      offsets = Map<String, int>.from(j['offsets'] ?? offsets);
      hijriAdjust = j['hijriAdj'] ?? 0;
      highLat = j['highLat'] ?? 'auto';
      fajrAngle = (j['fajrAngle'] as num?)?.toDouble();
      ishaAngle = (j['ishaAngle'] as num?)?.toDouble();
      ishaInterval = j['ishaInterval'] ?? 0;
      ramadanIsha = j['ramadanIsha'] ?? true;
      dstShift = j['dst'] ?? 0;
      final a = j['alerts'] as Map<String, dynamic>?;
      if (a != null) {
        alerts = a.map(
          (k, v) =>
              MapEntry(k, PrayerAlert.fromJson(Map<String, dynamic>.from(v))),
        );
        for (final p in [
          Prayer.fajr,
          Prayer.dhuhr,
          Prayer.asr,
          Prayer.maghrib,
          Prayer.isha,
        ]) {
          alerts.putIfAbsent(p.name, () => PrayerAlert(mode: 3));
        }
      }
      adhanVoice = j['voice2'] ?? adhanVoice;
      fajrVoice = j['fajrVoice2'] ?? fajrVoice;
      vibrate = j['vibrate'] ?? true;
      alertTone = const {'system', 'bell', 'chime'}.contains(j['atone'])
          ? j['atone'] as String
          : 'system';
      adhanStream = j['stream'] ?? 0;
      adhanVolume = (j['adhanVol'] ?? 0.8).toDouble();
      adhanLoud = j['adhanLoud'] ?? true;
      adhanStopVolume = j['adhanStopVolume'] is bool
          ? j['adhanStopVolume']
          : true;
      adhanStopPower = j['adhanStopPower'] is bool ? j['adhanStopPower'] : true;
      adhanStopFlip = j['adhanStopFlip'] is bool ? j['adhanStopFlip'] : true;
      adhanStopShake = j['adhanStopShake'] is bool
          ? j['adhanStopShake']
          : false;
      morningReminder = j['morning'] ?? true;
      eveningReminder = j['evening'] ?? true;
      kahfReminder = j['kahf'] ?? true;
      wirdReminder = j['wird'] ?? true;
      occasionReminder = j['occasions'] ?? true;
      eclipseReminder = j['eclipse'] ?? true;
      feastNotes = j['feasts'] ?? true;
      nightReminder = j['qiyam'] == true;
      reflectEvery = const {15, 30, 60}.contains(j['reflectEvery'])
          ? j['reflectEvery']
          : 30;
      accent =
          const {'sage', 'emerald', 'sky', 'sand', 'mono'}.contains(j['accent'])
          ? j['accent']
          : 'sage';
      skyStyle = const {'living', 'calm', 'oled'}.contains(j['sky'])
          ? j['sky']
          : 'living';
      glassLevel = ((j['glass'] ?? 2) as num).toInt().clamp(0, 2);
      uiScale = ((j['uiScale'] ?? 1.0) as num).toDouble().clamp(0.9, 1.25);
      startTab = ((j['startTab'] ?? 0) as num).toInt().clamp(0, 4);
      // T-72: tab 3 was Qibla, now «اسأل أوبة» — whoever opened on Qibla
      // opens on Today once (Qibla is a page now).
      if (j['tabsV2'] != true && startTab == 3) startTab = 0;
      dockLabels = j['dockLabels'] ?? true;
      widgetTheme = ((j['widgetTheme'] ?? 0) as num).toInt().clamp(0, 3);
      reduceMotion = j['reduceMotion'] ?? false;
      autoKhushoo = j['autoKhushoo'] ?? false;
      khushooRinger = j['khushooRinger'] is num
          ? (j['khushooRinger'] as num).toInt().clamp(0, 2)
          : 0;
      khushooDnd = j['khushooDnd'] == true;
      khushooCalls = j['khushooCalls'] != false;
      khushooMinutes = j['khushooMinutes'] is num
          ? (j['khushooMinutes'] as num).toInt() <= 0
                ? 0
                : (j['khushooMinutes'] as num).toInt().clamp(
                    khushooMin,
                    khushooMax,
                  )
          : 0;
      khushooHold = j['khushooHold'] != false;
      digits = const ['auto', 'arabic', 'latin'].contains(j['digits'])
          ? j['digits'] as String
          : 'auto';
      haptics = j['haptics'] is bool ? j['haptics'] as bool : true;
      final order =
          (j['todayOrder'] is List
                  ? (j['todayOrder'] as List).whereType<String>()
                  : const <String>[])
              .where(todayCards.contains)
              .toSet()
              .toList();
      todayOrder = [...order, ...todayCards.where((c) => !order.contains(c))];
      todayHidden =
          (j['todayHidden'] is List
                  ? (j['todayHidden'] as List).whereType<String>()
                  : const <String>[])
              .where(todayCards.contains)
              .toSet();
      showcaseSeen = j['showcaseSeen'] ?? '';
      lastSeenVersion = j['lastSeenVersion'] ?? '';
      fridayHour = j['fridayHour'] ?? true;
      // T-48: any interval (presets + custom), not only the old preset list —
      // 1, 2 and 10 minutes used to reset to 30 on the next launch.
      dhikrEvery = everyFrom(j['dhikrEvery'], 30);
      // T-28: the side dhikr became a default — switch it on once for people
      // who saved settings before it existed; after that their choice stands.
      if (j['sideDhikrDefaultV1'] != true) {
        if (dhikrEvery == 0) dhikrEvery = 30;
        j['dhikrFloat'] = true;
      }
      dhikrFloat = j['dhikrFloat'] != false;
      quietFrom = j['quietFrom'] ?? quietFrom;
      radioFavs = {
        if (j['radioFavs'] is List)
          for (final e in j['radioFavs'] as List)
            if (e is String) e,
      };
      radioLast = j['radioLast'] is String ? j['radioLast'] as String : '';
      radioVolume = j['radioVolume'] is num
          ? (j['radioVolume'] as num).toDouble().clamp(0.05, 1.0)
          : 1.0;
      radioAfterAdhan = j['radioAfterAdhan'] != false;
      radioAutoplay = j['radioAutoplay'] == true;
      salawatEvery = everyFrom(j['salawatEvery'], 60);
      salawatFrom =
          ((j['salawatFrom'] is num ? j['salawatFrom'] : salawatFrom) as num)
              .toInt()
              .clamp(0, 24 * 60 - 30);
      salawatTo = ((j['salawatTo'] is num ? j['salawatTo'] : salawatTo) as num)
          .toInt()
          .clamp(30, 24 * 60);
      if (salawatTo <= salawatFrom) {
        salawatTo = (salawatFrom + 60).clamp(30, 24 * 60);
      }
      salawatFriday = j['salawatFriday'] != false;
      salawatSound = salawatSounds.contains(j['salawatSound'])
          ? j['salawatSound'] as String
          : 'voice';
      dailyCap = j['dailyCap'] ?? dailyCap;
      quietDuringPrayer = j['quietPrayer'] ?? false;
      quietPrayerMode = j['quietPrayerMode'] ?? 0;
      quietPrayerAfter = j['quietPrayerAfter'] is num
          ? (j['quietPrayerAfter'] as num).toInt().clamp(
              quietAfterMin,
              quietAfterMax,
            )
          : 5;
      quietPrayerDuration = j['quietPrayerDur'] is num
          ? (j['quietPrayerDur'] as num).toInt().clamp(quietDurMin, quietDurMax)
          : 20;
      checkUpdates = j['checkUpdates'] ?? true;
      updateChannelManual = j['updateChannelManual'] == true;
      if (updateChannelManual) {
        updateChannel = j['updateChannel'] == 'beta' ? 'beta' : 'stable';
      } else {
        updateChannel = isBetaBuild
            ? 'beta'
            : (j['updateChannel'] == 'beta' ? 'beta' : 'stable');
      }
      lastUpdateCheck = j['lastUpdateCheck'] ?? 0;
      dismissedVersion = j['dismissedVer'] ?? '';
      openChime = j['chime'] ?? true;
      adhkarDone = Map<String, String>.from(j['adhkarDone'] ?? {});
      muteUntil = j['muteUntil'] ?? '';
      ongoingNext = j['ongoing'] ?? false;
      customVoices = [
        for (final v in (j['customVoices'] as List? ?? []))
          CustomVoice.fromJson(Map<String, dynamic>.from(v)),
      ];
      // v1.2.0 catalog cleanup: drop removed recordings and replace Alafasy take 3 with the higher-quality stream.
      customVoices = [
        for (final v in customVoices)
          if (!const {'pl_152', 'pl_156'}.contains(v.id))
            CustomVoice(
              v.id,
              v.id == 'pl_153' ? 'منصور الزهراني (١)' : voiceTake(v.title),
              v.path,
              fajr: v.fajr,
            ),
      ];
      const removedAdhans = {'pl_152', 'pl_156'};
      if (removedAdhans.contains(adhanVoice)) adhanVoice = 'adhan_jazi';
      if (removedAdhans.contains(fajrVoice)) fajrVoice = 'fajr_jazi';
      for (final a in alerts.values) {
        if (removedAdhans.contains(a.voice)) a.voice = null;
      }
      // Some old builds listed recordings that were not actually bundled. Move those choices to
      // the audio that ships with the app so scheduled adhans never resolve to a missing raw file.
      if (!voiceAvailable(adhanVoice)) adhanVoice = 'adhan_jazi';
      if (!voiceAvailable(fajrVoice)) fajrVoice = 'fajr_jazi';
      reciter = j['reciter'] ?? reciter;
      quranFont = j['quranFont'] ?? quranFont;
      quranMushafMode = j['quranMushafMode'] is bool
          ? j['quranMushafMode'] as bool
          : true;
      quranPaperTheme =
          const [
            'auto',
            'cream',
            'night',
            'sage',
            'sepia',
          ].contains(j['quranPaperTheme'])
          ? j['quranPaperTheme'] as String
          : 'auto';
      quranLineHeight = ((j['quranLineHeight'] ?? 2.05) as num)
          .toDouble()
          .clamp(1.65, 2.55);
      customTasbih = List<String>.from(j['customTasbih'] ?? const []);
      themeMode = j['themeMode'] ?? themeMode;
      appLocale = j['appLocale'] ?? appLocale;
      muezzinSort = j['muezzinSort'] ?? muezzinSort;
      reciterSort = j['reciterSort'] ?? reciterSort;
      dhikrSize = ((j['dhikrSize'] ?? 24) as num).toDouble().clamp(16, 40);
      final df = j['dhikrFont'];
      if (df is String && SKFontsGuard.dhikr.contains(df)) dhikrFont = df;
      sideEvery = ((j['sideEvery'] ?? 0) as num).toInt();
      if (sideEvery != 0) sideEvery = sideEvery.clamp(1, 24 * 60);
      if (sideEvery > 0) {
        dhikrEvery = sideEvery;
        sideEvery = 0;
      }
      sideSecs = ((j['sideSecs'] ?? 0) as num).toInt();
      if (sideSecs != 0) sideSecs = sideSecs.clamp(3, 30);
      final sf = j['sideFont'];
      if (sf is String && SKFontsGuard.side.contains(sf)) sideFont = sf;
      sideSize = ((j['sideSize'] ?? 14.5) as num).toDouble().clamp(12, 22);
      sideLeft = j['sideLeft'] == true;
      sidePos = ((j['sidePos'] ?? 0.30) as num).toDouble().clamp(0.08, 0.80);
      sideOpacity = ((j['sideOpacity'] ?? 0.95) as num).toDouble().clamp(
        0.6,
        1,
      );
      sideLines = ((j['sideLines'] ?? 2) as num).toInt().clamp(1, 4);
      prayedToday = Map<String, bool>.from(j['prayed'] ?? {});
      prayedDay = j['prayedDay'] ?? '';
      prayedLog = _cleanLog(j['prayedLog']);
      prayedLogSeeded = j['prayedLogSeeded'] == true;
      qada = List<int>.from(j['qada'] ?? qada);
      tasbihTotal = j['tasbih'] ?? 0;
      saidDay = j['saidDay'] ?? '';
      said = Map<String, int>.from(j['said'] ?? {});
      prayedAt = Map<String, int>.from(j['prayedAt'] ?? {});
      favourites = Set<String>.from(j['favs'] ?? favourites);
      ayahBookmarks = Set<String>.from(j['ayahBm'] ?? []);
    } catch (_) {}
    _rollDay();
    if (migratedCityTimeZone) await save();
  }

  void _rollDay() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (prayedDay != today) {
      // a full day of five prayers keeps the streak going
      if (prayedToday.values.where((v) => v).length >= 5) {
        streak = streakDay.isEmpty ? 1 : streak + 1;
        streakDay = prayedDay;
      } else if (prayedDay.isNotEmpty) {
        streak = 0;
      }
      if (prayedDay.isNotEmpty) {
        final done = _fard.where((p) => prayedToday[p] ?? false).toList();
        if (done.isNotEmpty) prayedLog[prayedDay] = done;
        _trimLog(prayedLog);
      }
      prayedDay = today;
      prayedToday = {};
    }
  }

  /// Called after a prayer is marked, so the watch hears about it (set in main.dart).
  static void Function()? onPrayed;

  /// T-109: midnight passed while AWBAH stayed open. Without this a tick is
  /// weighed against yesterday's marks.
  void newDay() {
    if (prayedDay != dayKey()) save();
  }

  void markPrayed(String p, bool v, {DateTime? at}) {
    _rollDay();
    final was = prayedToday[p] ?? false;
    prayedToday[p] = v;
    if (v != was) _stamp(dayKey(), p, v ? at ?? DateTime.now() : null);
    if (v && !was) totalPrayed++;
    if (!v && was && totalPrayed > 0) totalPrayed--;
    save().then((_) => onPrayed?.call());
    if (v && !was) {
      Achievements.I.recordPrayer(p, done: true).catchError((_) {});
    }
  }

  void _stamp(String day, String p, DateTime? at) {
    prayedAt.remove('$day:$p');
    if (at != null) prayedAt['$day:$p'] = at.millisecondsSinceEpoch;
    final old = dayKey(DateTime.now().plusDays(-2));
    prayedAt.removeWhere((k, _) => k.compareTo(old) < 0);
  }

  /// T-104: marks [p] on [day], which may be yesterday: the night's
  /// self-reflection goes on past midnight.
  void markPrayedOn(String day, String p, bool v) {
    _rollDay();
    if (day == prayedDay) return markPrayed(p, v);
    if (!_fard.contains(p) || !_dayRe.hasMatch(day)) return;
    final l = {...?prayedLog[day]};
    if (!(v ? l.add(p) : l.remove(p))) return;
    if (l.isEmpty) {
      prayedLog.remove(day);
    } else {
      prayedLog[day] = _fard.where(l.contains).toList();
    }
    totalPrayed = max(0, totalPrayed + (v ? 1 : -1));
    // midnight ended the streak before the last prayer was marked: give it back
    if (v && l.length == 5 && day == dayKey(DateTime.now().plusDays(-1))) {
      var run = 0;
      for (var d = DateTime.parse(day); prayedLog[dayKey(d)]?.length == 5;) {
        run++;
        d = d.plusDays(-1);
      }
      if (run > streak) {
        streak = run;
        streakDay = day;
      }
    }
    save();
  }

  static String dayKey([DateTime? d]) =>
      (d ?? DateTime.now()).toIso8601String().substring(0, 10);

  /// Morning / evening adhkar finished today (from the app or the «قريت ✓» button on the watch).
  bool adhkarRead(String which) => adhkarDone[which] == dayKey();
  void markAdhkar(String which) {
    final already = adhkarDone[which] == dayKey();
    adhkarDone[which] = dayKey();
    save();
    onDone?.call(which);
    if (!already) {
      final isMorning = which == 'morning';
      Achievements.I
          .recordAdhkar(
            which,
            isMorning ? 'أذكار الصباح' : 'أذكار المساء',
            isMorning ? 'Morning Adhkar' : 'Evening Adhkar',
          )
          .catchError((_) {});
    }
  }

  /// Forget the in-memory copy and read what other isolates (notification buttons, the watch) wrote.
  Future<void> reload() async {
    await _sp.reload();
    await load();
    notifyListeners();
  }

  Future<void> save() async {
    _rollDay();
    await _sp.setString(_key, jsonEncode(_toJson()));
    notifyListeners();
  }

  Map<String, dynamic> _toJson() => {
    'onboarded': onboarded,
    'pitched': accountPitched,
    'name': name,
    'streak': streak,
    'streakDay': streakDay,
    'totalPrayed': totalPrayed,
    'city': city,
    'lat': lat,
    'lng': lng,
    'manual': manualLocation,
    'timeZoneId': timeZoneId,
    'method': method,
    'autoMethod': automaticMethod,
    'hanafi': hanafiAsr,
    'offsets': offsets,
    'hijriAdj': hijriAdjust,
    'highLat': highLat,
    'fajrAngle': fajrAngle,
    'ishaAngle': ishaAngle,
    'ishaInterval': ishaInterval,
    'ramadanIsha': ramadanIsha,
    'dst': dstShift,
    'alerts': alerts.map((k, v) => MapEntry(k, v.toJson())),
    'voice2': adhanVoice,
    'fajrVoice2': fajrVoice,
    'vibrate': vibrate,
    'atone': alertTone,
    'stream': adhanStream,
    'adhanVol': adhanVolume,
    'adhanLoud': adhanLoud,
    'adhanStopVolume': adhanStopVolume,
    'adhanStopPower': adhanStopPower,
    'adhanStopFlip': adhanStopFlip,
    'adhanStopShake': adhanStopShake,
    'morning': morningReminder,
    'evening': eveningReminder,
    'kahf': kahfReminder,
    'wird': wirdReminder,
    'occasions': occasionReminder,
    'eclipse': eclipseReminder,
    'feasts': feastNotes,
    'qiyam': nightReminder,
    'reflectEvery': reflectEvery,
    'accent': accent,
    'sky': skyStyle,
    'glass': glassLevel,
    'uiScale': uiScale,
    'startTab': startTab,
    'tabsV2': true,
    'dockLabels': dockLabels,
    'widgetTheme': widgetTheme,
    'reduceMotion': reduceMotion,
    'autoKhushoo': autoKhushoo,
    'khushooRinger': khushooRinger,
    'khushooDnd': khushooDnd,
    'khushooCalls': khushooCalls,
    'khushooMinutes': khushooMinutes,
    'khushooHold': khushooHold,
    'digits': digits,
    'haptics': haptics,
    'todayOrder': todayOrder,
    'todayHidden': todayHidden.toList(),
    'showcaseSeen': showcaseSeen,
    'lastSeenVersion': lastSeenVersion,
    'fridayHour': fridayHour,
    'dhikrEvery': dhikrEvery,
    'dhikrFloat': dhikrFloat,
    'sideDhikrDefaultV1': true,
    'quietFrom': quietFrom,
    'radioFavs': radioFavs.toList(),
    'radioLast': radioLast,
    'radioVolume': radioVolume,
    'radioAfterAdhan': radioAfterAdhan,
    'radioAutoplay': radioAutoplay,
    'salawatEvery': salawatEvery,
    'salawatFrom': salawatFrom,
    'salawatTo': salawatTo,
    'salawatFriday': salawatFriday,
    'salawatSound': salawatSound,
    'dailyCap': dailyCap,
    'quietPrayer': quietDuringPrayer,
    'quietPrayerMode': quietPrayerMode,
    'quietPrayerAfter': quietPrayerAfter,
    'quietPrayerDur': quietPrayerDuration,
    'checkUpdates': checkUpdates,
    'updateChannel': updateChannel,
    'updateChannelManual': updateChannelManual,
    'lastUpdateCheck': lastUpdateCheck,
    'dismissedVer': dismissedVersion,
    'chime': openChime,
    'adhkarDone': adhkarDone,
    'muteUntil': muteUntil,
    'ongoing': ongoingNext,
    'customVoices': [for (final v in customVoices) v.toJson()],
    'reciter': reciter,
    'quranFont': quranFont,
    'quranMushafMode': quranMushafMode,
    'quranPaperTheme': quranPaperTheme,
    'quranLineHeight': quranLineHeight,
    'customTasbih': customTasbih,
    'themeMode': themeMode,
    'appLocale': appLocale,
    'muezzinSort': muezzinSort,
    'reciterSort': reciterSort,
    'dhikrSize': dhikrSize,
    'dhikrFont': dhikrFont,
    'sideEvery': sideEvery,
    'sideSecs': sideSecs,
    'sideFont': sideFont,
    'sideSize': sideSize,
    'sideLeft': sideLeft,
    'sidePos': sidePos,
    'sideOpacity': sideOpacity,
    'sideLines': sideLines,
    'prayed': prayedToday,
    'prayedDay': prayedDay,
    'prayedLog': prayedLog,
    'prayedLogSeeded': prayedLogSeeded,
    'qada': qada,
    'tasbih': tasbihTotal,
    'saidDay': saidDay,
    'said': said,
    'prayedAt': prayedAt,
    'favs': favourites.toList(),
    'ayahBm': ayahBookmarks.toList(),
  };

  /// Drops the damaged fields of a stored/restored save, so one bad value
  /// falls back to its default instead of losing everything read after it.
  Map<String, dynamic> _sound(Map<String, dynamic> j) {
    final shape = _toJson();
    j.removeWhere((k, v) {
      if (v == null) return false;
      if (k == 'fajrAngle' || k == 'ishaAngle') return v is! num;
      if (k == 'timeZoneId') return v is! String;
      return switch (shape[k]) {
        int() => v is! int,
        double() => v is! num,
        bool() => v is! bool,
        String() => v is! String,
        List() => v is! List,
        Map() => v is! Map,
        _ => false,
      };
    });
    void items(String k, bool Function(dynamic) ok) {
      final v = j[k];
      if (v is List) j[k] = v.where(ok).toList();
      if (v is Map) {
        j[k] = <String, dynamic>{
          for (final e in v.entries)
            if (ok(e.value)) '${e.key}': e.value,
        };
      }
    }

    items('offsets', (v) => v is int && v.abs() <= 24 * 60);
    items('prayed', (v) => v is bool);
    items('adhkarDone', (v) => v is String);
    items('said', (v) => v is int && v >= 0);
    items('prayedAt', (v) => v is int && v > 0);
    for (final k in ['favs', 'ayahBm', 'customTasbih', 'radioFavs']) {
      items(k, (v) => v is String);
    }
    items('alerts', (v) => _parses(() => PrayerAlert.fromJson({...v})));
    items('customVoices', (v) => _parses(() => CustomVoice.fromJson({...v})));
    final q = j['qada'];
    if (q is List && (q.length != 5 || q.any((v) => v is! int || v < 0))) {
      j.remove('qada');
    }
    final la = j['lat'], ln = j['lng'];
    if ((la is num && la.abs() > 90) || (ln is num && ln.abs() > 180)) {
      for (final k in ['lat', 'lng', 'city', 'manual', 'timeZoneId']) {
        j.remove(k);
      }
    }
    return j;
  }

  static bool _parses(void Function() read) {
    try {
      read();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Back to the calculation defaults (keeps location, alerts and history).
  void resetCalculation() {
    method = 'egyptian';
    automaticMethod = true;
    hanafiAsr = false;
    offsets = {for (final p in Prayer.values) p.name: 0};
    highLat = 'auto';
    fajrAngle = null;
    ishaAngle = null;
    ishaInterval = 0;
    dstShift = 0;
  }
}

/// Adhan recordings bundled with the app (Android raw resources, so they work as alarm sounds).
class Voice {
  const Voice(
    this.id,
    this._title,
    this.origin, {
    this.fajr = false,
    this._titleEn,
  });
  final String id;
  final String _title;
  final String? _titleEn;
  String get title => L10n.isEn ? L10n.t(_titleEn ?? _title) : _title;
  final String origin;
  final bool fajr;
}

const voices = [
  Voice(
    'adhan_jazi',
    'محمد جازي عبدالله · الأذان الشهير',
    'الأردن',
    titleEn: 'Mohammad Jazi Abdullah · the well-known adhan',
  ),
  Voice(
    'fajr_jazi',
    'أذان الفجر · محمد جازي عبدالله',
    'الأردن',
    fajr: true,
    titleEn: 'Fajr adhan · Mohammad Jazi Abdullah',
  ),
];

String voiceTitle(String id, {bool ar = false}) {
  for (final v in voices) {
    if (v.id == id) return ar ? v._title : v.title;
  }
  for (final v in Settings.I.customVoices) {
    if (v.id == id) return ar ? v.title : properName(v.title);
  }
  return L10n.tr('الأذان', 'Adhan');
}

const methods = {
  'egyptian': 'الهيئة المصرية العامة للمساحة',
  'umm_al_qura': 'أم القرى (مكة)',
  'muslim_world_league': 'رابطة العالم الإسلامي',
  'karachi': 'جامعة العلوم الإسلامية، كراتشي',
  'dubai': 'دبي',
  'kuwait': 'الكويت',
  'qatar': 'قطر',
  'singapore': 'سنغافورة / ماليزيا',
  'turkey': 'تركيا (ديانت)',
  'tehran': 'طهران',
  'north_america': 'أمريكا الشمالية (ISNA)',
  'moon_sighting_committee': 'لجنة رؤية الهلال',
};

const highLatNames = {
  'auto': 'تلقائي',
  'middle': 'منتصف الليل',
  'seventh': 'سُبع الليل',
  'twilight': 'زاوية الشفق',
};

/// The method's name in the app's language (the maps above keep the stored ids).
String methodLabel(String id) => switch (id) {
  'egyptian' => L10n.tr(methods[id]!, 'Egyptian General Authority of Survey'),
  'umm_al_qura' => L10n.tr(methods[id]!, 'Umm al-Qura (Makkah)'),
  'muslim_world_league' => L10n.tr(methods[id]!, 'Muslim World League'),
  'karachi' => L10n.tr(methods[id]!, 'University of Islamic Sciences, Karachi'),
  'dubai' => L10n.tr(methods[id]!, 'Dubai'),
  'kuwait' => L10n.tr(methods[id]!, 'Kuwait'),
  'qatar' => L10n.tr(methods[id]!, 'Qatar'),
  'singapore' => L10n.tr(methods[id]!, 'Singapore / Malaysia'),
  'turkey' => L10n.tr(methods[id]!, 'Turkey (Diyanet)'),
  'tehran' => L10n.tr(methods[id]!, 'Tehran'),
  'north_america' => L10n.tr(methods[id]!, 'North America (ISNA)'),
  'moon_sighting_committee' => L10n.tr(methods[id]!, 'Moonsighting Committee'),
  _ => methods[id] ?? id,
};

String highLatLabel(String id) => switch (id) {
  'middle' => L10n.tr(highLatNames[id]!, 'Middle of the night'),
  'seventh' => L10n.tr(highLatNames[id]!, 'Seventh of the night'),
  'twilight' => L10n.tr(highLatNames[id]!, 'Twilight angle'),
  _ => L10n.tr('تلقائي', 'Auto'),
};

class City {
  const City(
    this.name,
    this.lat,
    this.lng, [
    this.method = 'egyptian',
    this.timeZoneId = 'Africa/Cairo',
  ]);
  final String name;
  final double lat;
  final double lng;
  final String method;
  final String timeZoneId;
}

const cities = [
  // مصر (جميع المحافظات والمدن الكبرى)
  City('القاهرة', 30.0444, 31.2357),
  City('الجيزة', 30.0131, 31.2089),
  City('البدرشين', 29.8520, 31.2770),
  City('الإسكندرية', 31.2001, 29.9187),
  City('المنصورة', 31.0409, 31.3785),
  City('طنطا', 30.7865, 31.0004),
  City('الزقازيق', 30.5877, 31.5020),
  City('بورسعيد', 31.2653, 32.3019),
  City('السويس', 29.9668, 32.5498),
  City('الإسماعيلية', 30.5965, 32.2715),
  City('دمياط', 31.4175, 31.8144),
  City('كفر الشيخ', 31.1107, 30.9388),
  City('دمنهور', 31.0341, 30.4682),
  City('بنها', 30.4660, 31.1848),
  City('شبين الكوم', 30.5503, 31.0106),
  City('الفيوم', 29.3084, 30.8428),
  City('بني سويف', 29.0661, 31.0994),
  City('المنيا', 28.1099, 30.7503),
  City('أسيوط', 27.1809, 31.1837),
  City('سوهاج', 26.5591, 31.6957),
  City('قنا', 26.1551, 32.7160),
  City('الأقصر', 25.6872, 32.6396),
  City('أسوان', 24.0889, 32.8998),
  City('الغردقة', 27.2579, 33.8116),
  City('شرم الشيخ', 27.9158, 34.3300),
  City('العريش', 31.1321, 33.8033),
  City('مرسى مطروح', 31.3543, 27.2373),
  City('الخارجة', 25.4390, 30.5586),
  // السعودية والخليج والعراق والشام
  City('مكة المكرمة', 21.4225, 39.8262, 'umm_al_qura', 'Asia/Riyadh'),
  City('المدينة المنورة', 24.4672, 39.6111, 'umm_al_qura', 'Asia/Riyadh'),
  City('الرياض', 24.7136, 46.6753, 'umm_al_qura', 'Asia/Riyadh'),
  City('جدة', 21.4858, 39.1925, 'umm_al_qura', 'Asia/Riyadh'),
  City('الدمام', 26.4207, 50.0888, 'umm_al_qura', 'Asia/Riyadh'),
  City('الطائف', 21.2854, 40.4262, 'umm_al_qura', 'Asia/Riyadh'),
  City('أبها', 18.2164, 42.5053, 'umm_al_qura', 'Asia/Riyadh'),
  City('تبوك', 28.3835, 36.5662, 'umm_al_qura', 'Asia/Riyadh'),
  City('دبي', 25.2048, 55.2708, 'dubai', 'Asia/Dubai'),
  City('أبوظبي', 24.4539, 54.3773, 'dubai', 'Asia/Dubai'),
  City('الشارقة', 25.3463, 55.4209, 'dubai', 'Asia/Dubai'),
  City('الكويت', 29.3759, 47.9774, 'kuwait', 'Asia/Kuwait'),
  City('الدوحة', 25.2854, 51.5310, 'qatar', 'Asia/Qatar'),
  City('المنامة', 26.2285, 50.5860, 'umm_al_qura', 'Asia/Bahrain'),
  City('مسقط', 23.5880, 58.3829, 'umm_al_qura', 'Asia/Muscat'),
  City('صنعاء', 15.3694, 44.1910, 'umm_al_qura', 'Asia/Aden'),
  City('عدن', 12.7855, 45.0187, 'umm_al_qura', 'Asia/Aden'),
  City('عمّان', 31.9454, 35.9284, 'egyptian', 'Asia/Amman'),
  City('القدس', 31.7683, 35.2137, 'egyptian', 'Asia/Jerusalem'),
  City('غزة', 31.5017, 34.4668, 'egyptian', 'Asia/Gaza'),
  City('دمشق', 33.5138, 36.2765, 'egyptian', 'Asia/Damascus'),
  City('حلب', 36.2021, 37.1343, 'egyptian', 'Asia/Damascus'),
  City('بيروت', 33.8938, 35.5018, 'egyptian', 'Asia/Beirut'),
  City('بغداد', 33.3152, 44.3661, 'egyptian', 'Asia/Baghdad'),
  City('البصرة', 30.5085, 47.7804, 'egyptian', 'Asia/Baghdad'),
  City('أربيل', 36.1911, 44.0092, 'egyptian', 'Asia/Baghdad'),
  // شمال أفريقيا والسودان والقرن الأفريقي
  City('الخرطوم', 15.5007, 32.5599, 'egyptian', 'Africa/Khartoum'),
  City('طرابلس', 32.8872, 13.1913, 'egyptian', 'Africa/Tripoli'),
  City('بنغازي', 32.1194, 20.0868, 'egyptian', 'Africa/Tripoli'),
  City('تونس', 36.8065, 10.1815, 'muslim_world_league', 'Africa/Tunis'),
  City('الجزائر', 36.7538, 3.0588, 'muslim_world_league', 'Africa/Algiers'),
  City('الرباط', 34.0209, -6.8416, 'muslim_world_league', 'Africa/Casablanca'),
  City(
    'الدار البيضاء',
    33.5731,
    -7.5898,
    'muslim_world_league',
    'Africa/Casablanca',
  ),
  City(
    'نواكشوط',
    18.0735,
    -15.9582,
    'muslim_world_league',
    'Africa/Nouakchott',
  ),
  City('مقديشو', 2.0469, 45.3182, 'muslim_world_league', 'Africa/Mogadishu'),
  // العالم الإسلامي والعالم
  City('إسطنبول', 41.0082, 28.9784, 'turkey', 'Europe/Istanbul'),
  City('أنقرة', 39.9334, 32.8597, 'turkey', 'Europe/Istanbul'),
  City('جاكرتا', -6.2088, 106.8456, 'singapore', 'Asia/Jakarta'),
  City('كوالالمبور', 3.1390, 101.6869, 'singapore', 'Asia/Kuala_Lumpur'),
  City('سنغافورة', 1.3521, 103.8198, 'singapore', 'Asia/Singapore'),
  City('إسلام آباد', 33.6844, 73.0479, 'karachi', 'Asia/Karachi'),
  City('كراتشي', 24.8607, 67.0011, 'karachi', 'Asia/Karachi'),
  City('دكا', 23.8103, 90.4125, 'karachi', 'Asia/Dhaka'),
  City('لندن', 51.5072, -0.1276, 'muslim_world_league', 'Europe/London'),
  City('باريس', 48.8566, 2.3522, 'muslim_world_league', 'Europe/Paris'),
  City('برلين', 52.5200, 13.4050, 'muslim_world_league', 'Europe/Berlin'),
  City('مدريد', 40.4168, -3.7038, 'muslim_world_league', 'Europe/Madrid'),
  City('نيويورك', 40.7128, -74.0060, 'north_america', 'America/New_York'),
  City('شيكاغو', 41.8781, -87.6298, 'north_america', 'America/Chicago'),
  City('تورونتو', 43.6532, -79.3832, 'north_america', 'America/Toronto'),
  City('سيدني', -33.8688, 151.2093, 'muslim_world_league', 'Australia/Sydney'),
];

/// Picks the calculation method most countries' mosques follow, from coordinates (rough boxes).
String methodFor(double lat, double lng) {
  bool box(double a, double b, double c, double d) =>
      lat >= a && lat <= b && lng >= c && lng <= d;
  if (box(10, 37.5, 24.5, 48.8)) {
    return 'egyptian'; // Egypt, Levant, Iraq, Sudan
  }
  if (box(12, 32.2, 34.5, 59.9)) {
    return 'umm_al_qura'; // Saudi Arabia, Yemen, Bahrain, Oman
  }
  if (box(22.6, 26.4, 51.5, 56.4)) return 'dubai'; // UAE
  if (box(28.5, 30.1, 46.5, 48.5)) return 'kuwait';
  if (box(24.4, 26.2, 50.7, 51.7)) return 'qatar';
  if (box(35.8, 42.2, 25.6, 44.8)) return 'turkey';
  if (box(24, 40, 44, 63.5)) return 'tehran';
  if (box(6, 37.1, 60.8, 93.0)) return 'karachi';
  if (box(-11, 20.5, 95, 141)) return 'singapore';
  if (box(14, 72, -170, -50)) return 'north_america';
  return 'muslim_world_league';
}

/// Allow-list for the adhkar font (a crafted backup can't inject an unknown family).
class SKFontsGuard {
  static const dhikr = {
    'ThmanyahSans',
    'Naskh',
    'AmiriQuran',
    'UthmanTN',
    'Kitab',
    'Qalam',
    'Hafs',
  };

  /// T-39: fonts the Android overlay may load (from flutter_assets) — allow-list only.
  static const side = {'ThmanyahSans', 'Naskh', 'AmiriQuran', 'Kitab', 'Qalam'};
}
