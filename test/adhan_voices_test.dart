import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakina/data/l10n.dart';
import 'package:sakina/data/settings.dart';
import 'package:sakina/services/audio.dart';
import 'package:sakina/services/notify.dart';
import 'package:sakina/services/updates.dart';

void main() {
  test(
    'catalog includes the requested muezzins and all Qatami adhan takes',
    () {
      final nafees = remoteAdhanById('pl_068');
      final qatami = remoteAdhanById('pl_197');
      expect(nafees?.muezzin, 'أحمد النفيس');
      expect(nafees?.url, endsWith('.mp3'));
      expect(nafees?.youtubeUrl, isNull);
      expect(qatami?.muezzin, 'ناصر القطامي');
      expect(qatami?.url, endsWith('.mp3'));
      expect(qatami?.youtubeUrl, isNull);
      expect(remoteAdhanById('pl_198')?.title, 'ناصر القطامي · أذان ٢');
      expect(remoteAdhanById('pl_199')?.title, 'ناصر القطامي · أذان ٣');
      expect(
        remoteAdhanById('pl_198')?.url,
        endsWith('198-nasser-al-qatami-1.mp3'),
      );
      expect(
        remoteAdhanById('pl_199')?.url,
        endsWith('199-nasser-al-qatami-2.mp3'),
      );
      expect(remoteAdhanById('pl_198')?.youtubeUrl, isNull);
      expect(remoteAdhanById('pl_199')?.youtubeUrl, isNull);
      expect(remoteAdhanById('pl_152'), isNull);
      expect(remoteAdhanById('pl_153')?.title, 'منصور الزهراني (١)');
      expect(remoteAdhanById('pl_156'), isNull);
      final alafasy3 = remoteAdhanById('alafasy_adhan_3_hq');
      expect(alafasy3?.title, 'مشاري راشد العفاسي (٣)');
      expect(alafasy3?.url, 'https://cdn.aladhan.com/audio/adhans/a9.mp3');
      expect(alafasy3?.duration, contains('128 kbps'));
    },
  );

  test(
    'saved Mansour catalog choices migrate to the remaining first take',
    () async {
      final s = Settings.I
        ..customVoices = [
          CustomVoice('pl_152', 'منصور الزهراني · ١', '/tmp/old.mp3'),
          CustomVoice('pl_153', 'منصور الزهراني · ٢', '/tmp/kept.mp3'),
          CustomVoice('pl_198', 'ناصر القطامي · ٢', '/tmp/qatami-2.mp3'),
          CustomVoice('pl_199', 'ناصر القطامي · ٣', '/tmp/qatami-3.mp3'),
          CustomVoice(
            'pl_156',
            'مشاري راشد العفاسي · ٣',
            '/tmp/old-alafasy-3.mp3',
          ),
        ]
        ..adhanVoice = 'pl_198'
        ..fajrVoice = 'pl_156';
      s.alerts[Prayer.isha.name]!.voice = 'pl_199';
      await s.save();
      await s.reload();

      expect(s.customVoices.map((v) => v.id), ['pl_153', 'pl_198', 'pl_199']);
      expect(s.customVoices.first.title, 'منصور الزهراني (١)');
      // titles saved by older builds get the new «(N)» form
      expect(s.customVoices[1].title, 'ناصر القطامي (٢)');
      expect(s.customVoices[2].title, 'ناصر القطامي (٣)');
      expect(s.adhanVoice, 'pl_198');
      expect(s.fajrVoice, 'fajr_jazi');
      expect(s.alerts[Prayer.isha.name]!.voice, 'pl_199');
    },
  );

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
    for (final p in [
      Prayer.fajr,
      Prayer.dhuhr,
      Prayer.asr,
      Prayer.maghrib,
      Prayer.isha,
    ]) {
      s.alerts[p.name] = PrayerAlert(mode: 3);
    }
    await s.save();
  });

  test(
    'each prayer resolves its own voice or falls back to the shared voice',
    () async {
      final s = Settings.I;
      // These remote voices are available after their first-listen download and must stay selectable.
      s.customVoices.addAll([
        CustomVoice('adhan_alafasy', 'العفاسي', '/tmp/adhan_alafasy.mp3'),
        CustomVoice(
          'fajr_makkah',
          'فجر مكة',
          '/tmp/fajr_makkah.mp3',
          fajr: true,
        ),
        CustomVoice('adhan_makkah', 'مكة', '/tmp/adhan_makkah.mp3'),
        CustomVoice('adhan_refaat', 'رفعت', '/tmp/adhan_refaat.mp3'),
      ]);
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
    },
  );

  test('deleting a custom voice clears every prayer pointing at it', () async {
    final s = Settings.I;
    s.customVoices.add(
      CustomVoice('pl_227', 'ياسر الدوسري', '/tmp/pl_227.mp3'),
    );
    s.alerts[Prayer.isha.name]!.voice = 'pl_227';
    expect(s.voiceFor(Prayer.isha), 'pl_227');

    s.customVoices.clear();
    s.forgetVoice('pl_227');
    expect(s.alerts[Prayer.isha.name]!.voice, isNull);
    expect(s.voiceFor(Prayer.isha), s.adhanVoice);
  });

  test(
    'quiet-during-prayer settings and widget inbox actions persist',
    () async {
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
    },
  );

  test('UpdateChecker.isNewer and channels handle stable vs beta releases', () {
    expect(UpdateChecker.isNewer('0.9.5', '0.9.4'), isTrue);
    expect(UpdateChecker.isNewer('1.0.0', '0.9.4'), isTrue);
    expect(UpdateChecker.isNewer('v0.10.0', '0.9.4'), isTrue);
    expect(UpdateChecker.isNewer('0.9.4', '0.9.4'), isFalse);
    expect(UpdateChecker.isNewer('0.9.3', '0.9.4'), isFalse);
    expect(UpdateChecker.isNewer('1.2.5.92-beta.3', '1.2.5.1'), isTrue);
    expect(UpdateChecker.isNewer('1.2.5.92', '1.2.5.92-beta.3'), isTrue);
    expect(UpdateChecker.isNewer('1.2.6.0', '1.2.5.92-beta.3'), isTrue);
    expect(UpdateChecker.isNewer('1.2.5.92-beta.4', '1.2.5.92-beta.3'), isTrue);
    expect(
      UpdateChecker.isNewer('1.2.5.92-beta.2', '1.2.5.92-beta.3'),
      isFalse,
    );

    final mockReleases = [
      {
        'tag_name': 'v1.2.5.92-beta.3',
        'draft': false,
        'prerelease': true,
        'assets': [
          {
            'name': 'AWBAH-v1.2.5.92-beta.3-awbah-mobile-universal.apk',
            'browser_download_url': 'https://github.com/Morfi28i/Awbah/releases/download/v1.2.5.92-beta.3/AWBAH-v1.2.5.92-beta.3-awbah-mobile-universal.apk',
          },
        ],
      },
      {
        'tag_name': 'v1.2.5.1',
        'draft': false,
        'prerelease': false,
        'assets': [
          {
            'name': 'AWBAH-v1.2.5.1-awbah-mobile-universal.apk',
            'browser_download_url': 'https://github.com/Morfi28i/Awbah/releases/download/v1.2.5.1/AWBAH-v1.2.5.1-awbah-mobile-universal.apk',
          },
        ],
      },
    ];
    final phoneBetaReleases = [
      {
        'tag_name': 'v1.2.5.98-beta.9',
        'draft': false,
        'prerelease': true,
        'assets': [
          {
            'name': 'AWBAH-v1.2.5.98-beta.9-awbah-phone.apk',
            'browser_download_url': 'https://github.com/Morfi28i/Awbah/releases/download/v1.2.5.98-beta.9/AWBAH-v1.2.5.98-beta.9-awbah-phone.apk',
          },
          {
            'name': 'AWBAH-v1.2.5.98-beta.9-awbah-watch-wearos.apk',
            'browser_download_url': 'https://github.com/Morfi28i/Awbah/releases/download/v1.2.5.98-beta.9/AWBAH-v1.2.5.98-beta.9-awbah-watch-wearos.apk',
          },
        ],
      },
    ];
    expect(
      UpdateChecker.pickBestRelease(
        phoneBetaReleases,
        localVersion: '1.2.5.97-beta.8',
        channel: 'beta',
      )?['tag_name'],
      'v1.2.5.98-beta.9',
    );
    expect(
      UpdateChecker.pickBestRelease(
        mockReleases,
        localVersion: '1.2.5.1',
        channel: 'stable',
      ),
      isNull,
    );
    expect(
      UpdateChecker.pickBestRelease(
        mockReleases,
        localVersion: '1.2.5.1',
        channel: 'beta',
      )?['tag_name'],
      'v1.2.5.92-beta.3',
    );

    // v1.2.6.0 Stable must reach stable users AND beta users on beta.11.
    Map<String, dynamic> rel(String tag, {bool pre = false}) => {
      'tag_name': tag,
      'prerelease': pre,
      'draft': false,
      'assets': [
        {
          'name': 'AWBAH-$tag-awbah-mobile-universal.apk',
          'browser_download_url':
              'https://github.com/Morfi28i/Awbah/releases/download/$tag/AWBAH-$tag-awbah-mobile-universal.apk',
        },
      ],
    };
    final stableDrop = [
      rel('v1.2.6.0'),
      rel('v1.2.5.99-beta.11', pre: true),
      rel('v1.2.5.1'),
    ];
    for (final c in const ['stable', 'beta']) {
      expect(
        UpdateChecker.pickBestRelease(
          stableDrop,
          localVersion: '1.2.5.1',
          channel: c,
        )?['tag_name'],
        'v1.2.6.0',
      );
    }
    expect(
      UpdateChecker.pickBestRelease(
        stableDrop,
        localVersion: '1.2.5.99-beta.11',
        channel: 'beta',
      )?['tag_name'],
      'v1.2.6.0',
    );
    expect(
      UpdateChecker.pickBestRelease(
        stableDrop,
        localVersion: '1.2.6.0',
        channel: 'beta',
      ),
      isNull,
    );
    // «Share AWBAH» fixed-name copies must never be taken as the update APK.
    final onlyShareCopy = [
      {
        'tag_name': 'v1.2.7.0',
        'prerelease': false,
        'draft': false,
        'assets': [
          {
            'name': 'AWBAH-Android.apk',
            'browser_download_url': 'https://github.com/Morfi28i/Awbah/releases/download/v1.2.7.0/AWBAH-Android.apk',
          },
        ],
      },
    ];
    expect(
      UpdateChecker.pickBestRelease(
        onlyShareCopy,
        localVersion: '1.2.6.0',
        channel: 'stable',
      ),
      isNull,
    );
  });

  test('adhanCatalog has unique IDs/URLs and rich muezzin coverage', () {
    final ids = adhanCatalog.map((a) => a.id).toSet();
    final urls = adhanCatalog.map((a) => a.url).toSet();
    final muezzins = adhanCatalog.map((a) => a.muezzin).toSet();

    expect(ids.length, adhanCatalog.length);
    expect(urls.length, adhanCatalog.length);
    expect(adhanCatalog.length, greaterThanOrEqualTo(237));
    expect(muezzins.length, greaterThanOrEqualTo(160));
    expect(adhanCatalog.where((a) => a.fajr).length, greaterThanOrEqualTo(15));
    expect(adhanCatalog.where((a) => a.group == AdhanGroup.haram), isNotEmpty);
    expect(adhanCatalog.where((a) => a.group == AdhanGroup.famous), isNotEmpty);
  });

  test(
    'L10n.resolve detects system language and persists Settings.appLocale',
    () async {
      expect(L10n.resolve('ar', const Locale('en', 'US')), const Locale('ar'));
      expect(L10n.resolve('en', const Locale('ar', 'EG')), const Locale('en'));
      expect(
        L10n.resolve('system', const Locale('en', 'US')),
        const Locale('en'),
      );
      expect(
        L10n.resolve('system', const Locale('ar', 'SA')),
        const Locale('ar'),
      );
      // T-50: a supported phone language is used.
      expect(
        L10n.resolve('system', const Locale('fr', 'FR')),
        const Locale('fr'),
      );
      // The device's next language counts when the first one isn't supported…
      expect(
        L10n.resolve(
          'system',
          const Locale('ja', 'JP'),
          preferred: const [Locale('ja', 'JP'), Locale('tr', 'TR')],
        ),
        const Locale('tr'),
      );
      // …and a device with none of AWBAH's languages gets English.
      expect(
        L10n.resolve('system', const Locale('ja', 'JP')),
        const Locale('en'),
      );
      // A language picked in AWBAH beats the device.
      expect(
        L10n.resolve(
          'ur',
          const Locale('fr', 'FR'),
          preferred: const [Locale('fr', 'FR')],
        ),
        const Locale('ur'),
      );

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
    },
  );

  test('Deeban and Al-Agawy reciters resolve to verified files', () {
    final deeban = reciterById('ahmad-deeban/r1');
    expect(deeban.name, 'أحمد ديبان');
    expect(
      surahUrl(deeban, 1),
      'https://cdn.mp3quran.net/audio/ahmad-deeban/r1/001.mp3',
    );
    final agawy = reciterById('hossam-agawy/r1');
    expect(agawy.name, 'حسام الأجاوي');
    // T-38: the complete 114-surah collection on archive.org
    expect(agawy.surahs, isEmpty);
    expect(surahUrl(agawy, 2), endsWith('/hossam-al-ajawi/002.mp3'));
    expect(agawy.has(2), isTrue);
    expect(agawy.surahCount, 114);
    // second-source surahs resolve to their own absolute URL
    // T-43: Islam Sobhi is complete (114) and plays ayah by ayah from archive.org
    final sobhi = reciterById('islam-sobhi/r1');
    expect(sobhi.surahCount, 114);
    expect(sobhi.has(37), isTrue);
    expect(sobhi.byAyah, isTrue);
    expect(
      ayahUrl(sobhi, 37, 1),
      'https://archive.org/download/Islam_Sobhi_Murattal/037001.mp3',
    );
    expect(surahUrl(sobhi, 1), isNot(contains('archive.org')));
    expect(deeban.has(37), isTrue);
    // Dibyan and Al-Agawy sit right after the default reciter
    expect(reciters.take(3).map((r) => r.id).toList(), [
      'mishary-alafasy/r1',
      'ahmad-deeban/r1',
      'hossam-agawy/r1',
    ]);
    expect(reciters.map((r) => r.id).toSet(), hasLength(reciters.length));
  });

  test('Recitation never plays a surah the reciter did not record', () async {
    final shamim = reciters.firstWhere((r) => r.surahCount < 114);
    final missing = List.generate(
      114,
      (i) => i + 1,
    ).firstWhere((n) => !shamim.has(n));
    expect(shamim.has(missing), isFalse);
    // (playback blocking in Recitation.start is verified on the emulator:
    // it needs the native audio plugin)
    expect(
      await Recitation.downloadSurah(shamim.id, missing, 7, (_) {}),
      isFalse,
    );
  });
}
