import 'dart:math' as math;

import 'l10n.dart';

/// T-75: live Qur'an radio by country.
///
/// Every stream was opened and played (real audio, HTTPS) on 2026-12-22, and is
/// listed under the same name in at least two places (the broadcaster or an
/// open radio directory). A station with no working stream is not listed:
/// Kuwait, Qatar, Morocco, Mauritania and Sudan are missing for that reason.
/// `flutter test tool/check_radio.dart` opens them all again.
class RadioStation {
  const RadioStation(
    this.id,
    this.cc,
    this.ar,
    this.en,
    this.placeAr,
    this.placeEn,
    this.lat,
    this.lng,
    this.urls, {
    this.national = true,
  });

  final String id;

  /// ISO country code, for the badge.
  final String cc;
  final String ar, en;
  final String placeAr, placeEn;

  /// Where it broadcasts from, for «the nearest to you».
  final double lat, lng;

  /// Tried in order: the next one is used when a stream is down.
  final List<String> urls;

  /// The country's public broadcaster (otherwise an independent station).
  final bool national;

  String get name => L10n.tr(ar, en);
  String get place => L10n.tr(placeAr, placeEn);
}

const radioStations = <RadioStation>[
  RadioStation(
    'eg',
    'EG',
    'إذاعة القرآن الكريم من القاهرة',
    'Holy Qur’an Radio, Cairo',
    'مصر',
    'Egypt',
    30.04,
    31.24,
    [
      'https://stream.radiojar.com/8s5u5tpdtwzuv',
      'https://radio.xecod.com/station/quran-cairo',
    ],
  ),
  RadioStation(
    'sa',
    'SA',
    'إذاعة القرآن الكريم السعودية',
    'Saudi Holy Qur’an Radio',
    'السعودية',
    'Saudi Arabia',
    24.71,
    46.68,
    ['https://stream.radiojar.com/4wqre23fytzuv'],
  ),
  RadioStation(
    'ae',
    'AE',
    'إذاعة القرآن الكريم من الشارقة',
    'Sharjah Qur’an Radio',
    'الإمارات',
    'United Arab Emirates',
    25.35,
    55.42,
    [
      'https://live.kwikmotion.com/smcquranlive/quranradiolive/playlist.m3u8',
      'https://l3.itworkscdn.net/smcquranlive/quranradiolive/icecast.audio',
    ],
  ),
  RadioStation(
    'om',
    'OM',
    'إذاعة القرآن الكريم العُمانية',
    'Oman Qur’an Radio',
    'عُمان',
    'Oman',
    23.59,
    58.41,
    [
      'https://partrdo.mangomolo.com/quranrdo.mp3',
      'https://partwota.cdn.mgmlcdn.com/quranrdoorg/quranrdo.stream_aac/chunklist.m3u8',
    ],
  ),
  RadioStation(
    'bh',
    'BH',
    'إذاعة القرآن الكريم البحرينية',
    'Bahrain Qur’an Radio',
    'البحرين',
    'Bahrain',
    26.23,
    50.59,
    [
      'https://5c7b683162943.streamlock.net/live/ngrp:radio-106-1_all/playlist.m3u8',
    ],
  ),
  RadioStation(
    'jo',
    'JO',
    'إذاعة القرآن الكريم الأردنية',
    'Jordan Qur’an Radio',
    'الأردن',
    'Jordan',
    31.95,
    35.93,
    ['https://jrtv-live.ercdn.net/jrradio/quranradio.m3u8'],
  ),
  RadioStation(
    'dz',
    'DZ',
    'إذاعة القرآن الكريم الجزائرية',
    'Algerian Qur’an Radio',
    'الجزائر',
    'Algeria',
    36.75,
    3.06,
    ['https://webradio1.tda.dz:8001/Coran_64K.mp3'],
  ),
  RadioStation(
    'tn',
    'TN',
    'إذاعة الزيتونة للقرآن الكريم',
    'Zitouna Qur’an Radio',
    'تونس',
    'Tunisia',
    36.81,
    10.18,
    ['https://radio.radiotunisienne.tn/radiozaitouna'],
  ),
  RadioStation(
    'tr',
    'TR',
    'إذاعة ديانت للقرآن',
    'Diyanet Qur’an Radio',
    'تركيا',
    'Türkiye',
    39.93,
    32.86,
    [
      'https://eustr73.mediatriple.net/videoonlylive/mtikoimxnztxlive/broadcast_5e3c14192aa92.smil/playlist.m3u8',
    ],
  ),
  RadioStation(
    'pk',
    'PK',
    'صوت القرآن من إسلام آباد',
    'Saut-ul-Qur’an, Islamabad',
    'باكستان',
    'Pakistan',
    33.68,
    73.05,
    ['https://whmsonic.radio.gov.pk:7002/stream?type=http&nocache=12'],
  ),
  RadioStation(
    'ly',
    'LY',
    'راديو المنير',
    'Almunir Radio',
    'ليبيا',
    'Libya',
    32.89,
    13.19,
    [
      'https://live.munir.ly/proxy/almunirtip/stream',
      'https://live.munir.ly/proxy/almunir/stream',
    ],
    national: false,
  ),
  RadioStation(
    'id',
    'ID',
    'راديو مُتيارا القرآن',
    'Radio Mutiara Qur’an',
    'إندونيسيا',
    'Indonesia',
    -6.97,
    110.42,
    ['https://radioislamindonesia.com/mutiaraquran.mp3'],
    national: false,
  ),
];

RadioStation? radioById(String id) {
  for (final s in radioStations) {
    if (s.id == id) return s;
  }
  return null;
}

/// The stations ordered by distance from ([lat], [lng]).
List<RadioStation> radioNearest(double lat, double lng) {
  double d(RadioStation s) {
    const r = math.pi / 180;
    final a =
        math.sin(lat * r) * math.sin(s.lat * r) +
        math.cos(lat * r) *
            math.cos(s.lat * r) *
            math.cos((s.lng - lng) * r);
    return math.acos(a.clamp(-1.0, 1.0));
  }

  return [...radioStations]..sort((a, b) => d(a).compareTo(d(b)));
}
