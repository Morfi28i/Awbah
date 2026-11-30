import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/audio.dart';
import 'package:sakina/services/notify.dart';
import 'package:sakina/services/updates.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final s = Settings.I;
    await s.load();
    s.adhanVoice = 'adhan_alafasy';
    s.fajrVoice = 'fajr_makkah';
    s.customVoices = [];
    s.quietDuringPrayer = false;
    s.quietPrayerMode = 0;
    s.quietPrayerAfter = 5;
    s.quietPrayerDuration = 20;
    s.tasbihTotal = 0;
    s.prayedToday = {};
    s.appLocale = 'system';
    L10n.sync(const Locale('ar'));
    for (final p in [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha]) {
      s.alerts[p.name] = PrayerAlert(mode: 3);
    }
    await s.save();
  });

  test('each prayer resolves its own voice or falls back to the shared voice', () async {
    final s = Settings.I;
    expect(s.voiceFor(Prayer.fajr), 'fajr_makkah');
    expect(s.voiceFor(Prayer.dhuhr), 'adhan_alafasy');
    expect(s.hasOwnVoice(Prayer.dhuhr), isFalse);

    s.alerts[Prayer.dhuhr.name]!.voice = 'adhan_makkah';
    s.alerts[Prayer.maghrib.name]!.voice = 'adhan_refaat';
    await s.save();

    expect(s.voiceFor(Prayer.dhuhr), 'adhan_makkah');
    expect(s.voiceFor(Prayer.asr), 'adhan_alafasy');
    expect(s.voiceFor(Prayer.maghrib), 'adhan_refaat');
    expect(s.hasOwnVoice(Prayer.dhuhr), isTrue);
    expect(s.hasOwnVoice(Prayer.maghrib), isTrue);
    expect(s.voicesSummary, contains('+2'));

    // reload from SharedPreferences to verify persistence
    await s.reload();
    expect(s.voiceFor(Prayer.dhuhr), 'adhan_makkah');
    expect(s.voiceFor(Prayer.maghrib), 'adhan_refaat');
    expect(s.voiceFor(Prayer.isha), 'adhan_alafasy');
  });

  test('deleting a custom voice clears every prayer pointing at it', () async {
    final s = Settings.I;
    s.customVoices.add(CustomVoice('pl_227', 'ياسر الدوسري', '/tmp/pl_227.mp3'));
    s.alerts[Prayer.isha.name]!.voice = 'pl_227';
    expect(s.voiceFor(Prayer.isha), 'pl_227');

    s.customVoices.clear();
    s.forgetVoice('pl_227');
    expect(s.alerts[Prayer.isha.name]!.voice, isNull);
    expect(s.voiceFor(Prayer.isha), s.adhanVoice);
  });

  test('quiet-during-prayer settings and widget inbox actions persist', () async {
    final s = Settings.I;
    s.quietDuringPrayer = true;
    s.quietPrayerMode = 1;
    s.quietPrayerAfter = 10;
    s.quietPrayerDuration = 30;
    await s.save();
    await s.reload();

    expect(s.quietDuringPrayer, isTrue);
    expect(s.quietPrayerMode, 1);
    expect(s.quietPrayerAfter, 10);
    expect(s.quietPrayerDuration, 30);

    expect(Inbox.apply('tasbih', '3', DateTime.now()), isTrue);
    expect(s.tasbihTotal, 3);

    expect(Inbox.apply('prayed_set', 'fajr:1', DateTime.now()), isTrue);
    expect(s.prayedToday['fajr'], isTrue);
    expect(Inbox.apply('prayed_set', 'fajr:0', DateTime.now()), isTrue);
    expect(s.prayedToday['fajr'], isFalse);
  });

  test('UpdateChecker.isNewer compares semantic versions accurately', () {
    expect(UpdateChecker.isNewer('0.9.5', '0.9.4'), isTrue);
    expect(UpdateChecker.isNewer('1.0.0', '0.9.4'), isTrue);
    expect(UpdateChecker.isNewer('v0.10.0', '0.9.4'), isTrue);
    expect(UpdateChecker.isNewer('0.9.4', '0.9.4'), isFalse);
    expect(UpdateChecker.isNewer('0.9.3', '0.9.4'), isFalse);
  });

  test('adhanCatalog has unique IDs/URLs and rich muezzin coverage', () {
    final ids = adhanCatalog.map((a) => a.id).toSet();
    final urls = adhanCatalog.map((a) => a.url).toSet();
    final muezzins = adhanCatalog.map((a) => a.muezzin).toSet();

    expect(ids.length, adhanCatalog.length);
    expect(urls.length, adhanCatalog.length);
    expect(adhanCatalog.length, greaterThanOrEqualTo(240));
    expect(muezzins.length, greaterThanOrEqualTo(160));
    expect(adhanCatalog.where((a) => a.fajr).length, greaterThanOrEqualTo(15));
    expect(adhanCatalog.where((a) => a.group == AdhanGroup.haram), isNotEmpty);
    expect(adhanCatalog.where((a) => a.group == AdhanGroup.famous), isNotEmpty);
  });

  test('L10n.resolve detects system language and persists Settings.appLocale', () async {
    expect(L10n.resolve('ar', const Locale('en', 'US')), const Locale('ar'));
    expect(L10n.resolve('en', const Locale('ar', 'EG')), const Locale('en'));
    expect(L10n.resolve('system', const Locale('en', 'US')), const Locale('en'));
    expect(L10n.resolve('system', const Locale('ar', 'SA')), const Locale('ar'));
    expect(L10n.resolve('system', const Locale('fr', 'FR')), const Locale('ar'));

    L10n.sync(const Locale('en'));
    expect(L10n.isEn, isTrue);
    expect(L10n.direction, TextDirection.ltr);
    expect(L10n.tr('اليوم', 'Today'), 'Today');
    expect(L10n.prayer(Prayer.fajr), 'Fajr');
    expect(L10n.prayer(Prayer.sunrise), 'Sunrise');
    expect(L10n.prayer(Prayer.dhuhr), 'Dhuhr');
    expect(L10n.prayer(Prayer.asr), 'Asr');
    expect(L10n.prayer(Prayer.maghrib), 'Maghrib');
    expect(L10n.prayer(Prayer.isha), 'Isha');

    L10n.sync(const Locale('ar'));
    expect(L10n.isEn, isFalse);
    expect(L10n.direction, TextDirection.rtl);
    expect(L10n.tr('اليوم', 'Today'), 'اليوم');
    expect(L10n.prayer(Prayer.fajr), 'الفجر');
    expect(L10n.prayer(Prayer.isha), 'العشاء');

    final s = Settings.I;
    expect(s.appLocale, 'system');
    s.appLocale = 'en';
    await s.save();
    await s.reload();
    expect(s.appLocale, 'en');

    s.appLocale = 'ar';
    await s.save();
    await s.reload();
    expect(s.appLocale, 'ar');
  });
}
