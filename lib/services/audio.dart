import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/l10n.dart';
import 'radio.dart';

part 'adhan_catalog.dart';

/// How the catalog is organised on the voices screen.
enum AdhanGroup { haram, famous, country, more }

const adhanGroupNames = {
  AdhanGroup.haram: 'الحرمين والمسجد الأقصى',
  AdhanGroup.famous: 'مشاهير المؤذنين والقرّاء',
  AdhanGroup.country: 'أذان البلاد والمساجد',
  AdhanGroup.more: 'مؤذنين من كل البلاد',
};

String adhanGroupLabel(AdhanGroup g) => switch (g) {
  AdhanGroup.haram => L10n.tr(
    adhanGroupNames[g]!,
    'The two Holy Mosques and Al-Aqsa',
  ),
  AdhanGroup.famous => L10n.tr(
    adhanGroupNames[g]!,
    'Well-known muezzins and reciters',
  ),
  AdhanGroup.country => L10n.tr(
    adhanGroupNames[g]!,
    'Adhan by country and mosque',
  ),
  AdhanGroup.more => L10n.tr(adhanGroupNames[g]!, 'Muezzins from every land'),
};

/// One downloadable adhan in the online catalog.
class RemoteAdhan {
  // ignore: prefer_initializing_formals
  const RemoteAdhan(
    this.id,
    this.title,
    this.origin,
    this.url, {
    this.fajr = false,
    this.group = AdhanGroup.more,
    this.duration = '',
    this._muezzin,
    this.youtubeUrl,
  });
  final String id;
  final String title;
  final String origin;
  final String url;
  final bool fajr;
  final AdhanGroup group;
  final String duration; // m:ss, for display
  final String? youtubeUrl;
  final String? _muezzin;
  String get muezzin => _muezzin ?? title;
}

const _pt = 'https://praytimes.org/audio/sunni/';
const _al = 'https://cdn.aladhan.com/audio/adhans/';

/// Sources chosen by the owner: praytimes.org, aladhan.com, prayertime.live (personal use).
/// The big prayertime.live library (~230 recordings, 160+ muezzins) is generated into adhan_catalog.dart.
const adhanCatalog = [
  RemoteAdhan(
    'dl_alafasy_dubai',
    'مشاري راشد العفاسي · دبي',
    'الكويت',
    '${_al}a4.mp3',
    group: AdhanGroup.famous,
    muezzin: 'مشاري راشد العفاسي',
  ),
  RemoteAdhan(
    'dl_alafasy_2',
    'مشاري راشد العفاسي (٤)',
    'الكويت',
    '${_al}a7.mp3',
    group: AdhanGroup.famous,
    muezzin: 'مشاري راشد العفاسي',
  ),
  RemoteAdhan(
    'dl_ozcan',
    'حافظ مصطفى أوزجان',
    'تركيا',
    '${_al}a2.mp3',
    group: AdhanGroup.famous,
  ),
  RemoteAdhan(
    'dl_naghshbandi',
    'سيد النقشبندي (٣)',
    'مصر',
    '${_pt}Naghshbandi.mp3',
    group: AdhanGroup.famous,
    muezzin: 'سيد النقشبندي',
  ),
  RemoteAdhan(
    'dl_yusufislam',
    'يوسف إسلام',
    'بريطانيا',
    '${_pt}Yusuf-Islam.mp3',
    group: AdhanGroup.famous,
  ),
  RemoteAdhan(
    'dl_halab',
    'أذان حلب',
    'سوريا',
    '${_pt}Adhan-Halab.mp3',
    group: AdhanGroup.country,
  ),
  RemoteAdhan('dl_hussaini', 'الحسيني', 'مصر', '${_pt}Al-Hussaini.mp3'),
  RemoteAdhan('dl_hafez', 'حافظ', 'مصر', '${_pt}Hafez.mp3'),
  RemoteAdhan('dl_saber', 'صابر', 'مصر', '${_pt}Saber.mp3'),
  RemoteAdhan(
    'dl_abdulghaffar',
    'عبد الغفار',
    'مصر',
    '${_pt}Abdul-Ghaffar.mp3',
  ),
  RemoteAdhan('dl_abdulhakam', 'عبد الحكم', 'مصر', '${_pt}Abdul-Hakam.mp3'),
  RemoteAdhan('dl_bakirbash', 'بكر باش', 'تركيا', '${_pt}Bakir-Bash.mp3'),
  RemoteAdhan('dl_hafizmurad', 'حافظ مراد', 'تركيا', '${_pt}Hafiz-Murad.mp3'),
  RemoteAdhan(
    'dl_sharifdoman',
    'شريف دومان',
    'تركيا',
    '${_pt}Sharif-Doman.mp3',
  ),
  ..._plCatalog,
];

/// On the web, the adhans bundled in the app (Android res/raw) are served from
/// `/sounds/<id>.mp3` next to the PWA (copied there at build time).
String webSoundUrl(String id) => Uri.base.resolve('sounds/$id.mp3').toString();

RemoteAdhan? remoteAdhanById(String id) {
  for (final a in adhanCatalog) {
    if (a.id == id) return a;
  }
  return null;
}

class Reciter {
  const Reciter(
    this.id,
    this.name,
    this.server,
    this.everyAyah, {
    this.origin = '',
    this.surahs = const [],
    this.files = const {},
  });
  final String id;
  final String name;
  final String
  server; // mp3quran / CDN: <server>/<001>.mp3, or direct .mp3 stream URL
  final String everyAyah; // everyayah.com folder or https base, for single ayat ('' = surah-only)
  final String origin;
  final List<int>
  surahs; // available surah numbers when partial (empty = all 114)
  final Map<int, String>
  files; // per-surah file names when a source doesn't follow <001>.mp3

  bool get hasEveryAyah => everyAyah.isNotEmpty;

  /// T-44: a whole-surah source with published ayah timings — plays ayah by
  /// ayah like Al-Minshawi (start at any ayah, follow, skip and repeat by ayah).
  bool get timed => !hasEveryAyah && timedReciters.contains(id);

  /// Plays ayah by ayah (separate files, or timings inside the surah file).
  bool get byAyah => hasEveryAyah || timed;

  /// Whether this reciter actually recorded surah [s] (verified against the source).
  bool has(int s) => surahs.isEmpty || surahs.contains(s);

  /// How many surahs this reciter recorded.
  int get surahCount => surahs.isEmpty ? 114 : surahs.length;

  /// T-36: never substitute another surah for one the reciter didn't record.
  int resolveSurah(int s) => s;
}

const _umairShamimSurahs = [
  1,
  2,
  3,
  4,
  5,
  6,
  7,
  8,
  9,
  10,
  12,
  14,
  15,
  16,
  17,
  19,
  20,
  22,
  24,
  25,
  26,
  27,
  33,
  36,
  37,
  38,
  39,
  40,
  47,
  48,
  49,
  50,
  51,
  52,
  55,
  56,
  57,
  66,
  67,
  69,
  82,
  85,
  87,
  91,
  95,
  99,
  109,
  112,
];

const _hazzaBalushiSurahs = [
  1,
  6,
  8,
  12,
  13,
  14,
  15,
  17,
  18,
  19,
  20,
  21,
  22,
  25,
  27,
  29,
  30,
  31,
  32,
  34,
  35,
  36,
  37,
  38,
  39,
  40,
  41,
  42,
  43,
  44,
  45,
  46,
  47,
  49,
  50,
  51,
  52,
  53,
  54,
  55,
  56,
  57,
  61,
  63,
  67,
  68,
  69,
  70,
  71,
  72,
  73,
  74,
  75,
  76,
  77,
  78,
  79,
  80,
  81,
  82,
  83,
  84,
  85,
  86,
  87,
  88,
  89,
  90,
  91,
  92,
  93,
  94,
  95,
  96,
  97,
  98,
  99,
  100,
  101,
  102,
  103,
  104,
  105,
  106,
  107,
  108,
  109,
  110,
  111,
  112,
  113,
  114,
];

const _baselMoanesSurahs = [
  1,
  2,
  4,
  7,
  8,
  9,
  11,
  14,
  15,
  16,
  18,
  20,
  22,
  23,
  25,
  28,
  29,
  30,
  31,
  34,
  35,
  36,
  37,
  42,
  43,
  44,
  45,
  46,
  47,
  50,
  52,
  53,
  54,
  55,
  56,
  57,
  59,
  60,
  61,
  62,
  63,
  64,
  67,
  68,
  69,
  73,
  74,
  75,
  77,
  78,
  82,
  83,
  84,
  85,
  86,
  87,
  88,
  89,
  90,
  91,
  92,
  93,
  99,
  103,
  106,
  107,
  109,
  112,
  113,
  114,
];

/// 55 renowned & beloved reciters (default ordered by popularity) — every audio endpoint verified HTTP 200/206.
/// T-38: complete surahs found on a second source (archive.org), verified 200
/// audio/mpeg and full-length for the reciter's own pace.
const _hazzaBalushiExtra = {
  27: 'https://archive.org/download/An-Naml-Hazza-Al_Balushi/027.mp3',
};
const _baselMoanesExtra = {
  // T-43: complete Ya-Sin (1-83), same reciter, verified HEAD 200 / 1056 s
  36: 'https://archive.org/download/basil-muannis-recitations/036-01%20-%20%D8%B3%D9%88%D8%B1%D8%A9%20%D9%8A%D8%B3%201-83.mp3',
  45: 'https://archive.org/download/basil-muannis-recitations/045%20-%20%D8%B3%D9%88%D8%B1%D8%A9%20%D8%A7%D9%84%D8%AC%D8%A7%D8%AB%D9%8A%D8%A9.mp3',
};

const reciters = [
  Reciter(
    'mishary-alafasy/r1',
    'مشاري راشد العفاسي',
    'https://server8.mp3quran.net/afs/',
    'Alafasy_128kbps',
    origin: 'الكويت',
  ),
  Reciter(
    'ahmad-deeban/r1',
    'أحمد ديبان',
    'https://cdn.mp3quran.net/audio/ahmad-deeban/r1/',
    '',
    origin: 'مصر',
  ),
  Reciter(
    'hossam-agawy/r1',
    'حسام الأجاوي',
    // T-38: the complete 114-surah collection (archive.org/details/hossam-al-ajawi)
    'https://archive.org/download/hossam-al-ajawi/',
    '',
    origin: 'مصر',
  ),
  Reciter(
    'islam-sobhi/r1',
    'إسلام صبحي',
    'https://cdn.mp3quran.net/audio/islam-sobhi/r1/',
    // T-43: all 6236 ayat, Hafs, same recording as mp3quran — 114/114 and
    // ayah by ayah (archive.org/details/Islam_Sobhi_Murattal, verified HEAD 200)
    'https://archive.org/download/Islam_Sobhi_Murattal/',
    origin: 'مصر',
  ),
  Reciter(
    'ahmed-neana/r1',
    'أحمد نعينع',
    'https://server11.mp3quran.net/ahmad_nu/',
    'Ahmed_Neana_128kbps',
    origin: 'مصر',
  ),
  Reciter(
    'umair-shamim/r1',
    'عمير شميم',
    'https://archive.org/download/amir-shamim/',
    '',
    origin: 'الهند',
    surahs: _umairShamimSurahs,
  ),
  Reciter(
    'anas-emadi/r1',
    'أنس عمادي',
    'https://cdn.mp3quran.net/audio/anas-emadi/r1/',
    '',
    origin: 'البحرين',
  ),
  Reciter(
    'bandar-baleela/r1',
    'بندر بليلة',
    'https://cdn.mp3quran.net/audio/bandar-baleela/r1/',
    '',
    origin: 'السعودية',
  ),
  Reciter(
    'faisal-hajri/r1',
    'فيصل الهاجري',
    'https://cdn.mp3quran.net/audio/faisal-hajri/r1/',
    '',
    origin: 'الكويت',
  ),
  Reciter(
    'abdulrahman-majed/r1',
    'عبدالرحمن الماجد',
    'https://cdn.mp3quran.net/audio/abdulrahman-majed/r1/',
    '',
    origin: 'السعودية',
  ),
  Reciter(
    'hazza-balushi/r1',
    'هزاع البلوشي',
    'https://cdn.mp3quran.net/audio/hazza-balushi/r1/',
    '',
    origin: 'عُمان',
    surahs: _hazzaBalushiSurahs,
    files: _hazzaBalushiExtra,
  ),
  Reciter(
    'basel-moanes/r1',
    'باسل مؤنس',
    'https://archive.org/download/basil-mounes/',
    '',
    origin: 'مصر',
    surahs: _baselMoanesSurahs,
    files: _baselMoanesExtra,
  ),
  Reciter(
    'haitham-dukhain/r1',
    'هيثم الدخين',
    'https://cdn.mp3quran.net/audio/haitham-dukhain/r1/',
    '',
    origin: 'السعودية',
  ),
  Reciter(
    'ahmed-obaid/r1',
    'أحمد العبيد',
    'https://media.way2quran.com/ahmed-mohammed-al-abaid/hafs-an-asim/',
    '',
    origin: 'السعودية',
  ),
  Reciter(
    'osama-kharma/r1',
    'أسامة خرمة',
    'https://d3ctxlq1ktw2nl.cloudfront.net/staging/2026-9-5/433401194-44100-2-a9e30d444ec48.mp3',
    '',
    origin: 'فلسطين',
    surahs: [7],
  ),
  Reciter(
    'abdullah-qarafi/r1',
    'عبدالله القرافي',
    'https://cdn.mp3quran.net/audio/abdullah-qarafi/r1/',
    '',
    origin: 'السعودية',
  ),
  Reciter(
    'mohamed-obada/r1',
    'محمد عبادة',
    'https://media.way2quran.com/muhammad-abadh/hafs-an-asim/',
    '',
    origin: 'مصر',
  ),
  Reciter(
    'muhammad-luhaidan/r1',
    'محمد اللحيدان',
    'https://cdn.mp3quran.net/audio/muhammad-luhaidan/r1/',
    '',
    origin: 'السعودية',
  ),
  Reciter(
    'badr-turki/r1',
    'بدر التركي',
    'https://cdn.mp3quran.net/audio/badr-turki/r1/',
    '',
    origin: 'السعودية',
  ),
  Reciter(
    'abdulbasit-abdulsamad/r3',
    'عبد الباسط عبد الصمد · مرتل',
    'https://server7.mp3quran.net/basit/',
    'Abdul_Basit_Murattal_192kbps',
    origin: 'مصر',
  ),
  Reciter(
    'abdulbasit-abdulsamad/r1',
    'عبد الباسط عبد الصمد · مجوّد',
    'https://server7.mp3quran.net/basit/Almusshaf-Al-Mojawwad/',
    'Abdul_Basit_Mujawwad_128kbps',
    origin: 'مصر',
  ),
  Reciter(
    'muhammad-minshawi/r1',
    'محمد صديق المنشاوي · مرتل',
    'https://server10.mp3quran.net/minsh/',
    'Minshawy_Murattal_128kbps',
    origin: 'مصر',
  ),
  Reciter(
    'muhammad-minshawi/r2',
    'محمد صديق المنشاوي · مجوّد',
    'https://server10.mp3quran.net/minsh/Almusshaf-Al-Mojawwad/',
    'Minshawy_Mujawwad_192kbps',
    origin: 'مصر',
  ),
  Reciter(
    'mahmoud-husary/r1',
    'محمود خليل الحصري · مرتل',
    'https://server13.mp3quran.net/husr/',
    'Husary_128kbps',
    origin: 'مصر',
  ),
  Reciter(
    'mahmoud-husary/mujawwad',
    'محمود خليل الحصري · مجوّد',
    'https://server13.mp3quran.net/husr/Almusshaf-Al-Mojawwad/',
    'Husary_128kbps_Mujawwad',
    origin: 'مصر',
  ),
  Reciter(
    'maher-muaiqly/r1',
    'ماهر المعيقلي',
    'https://server12.mp3quran.net/maher/',
    'MaherAlMuaiqly128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'abdulrahman-sudais/r1',
    'عبد الرحمن السديس',
    'https://server11.mp3quran.net/sds/',
    'Abdurrahmaan_As-Sudais_192kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'saud-shuraim/r1',
    'سعود الشريم',
    'https://server7.mp3quran.net/shur/',
    'Saood_ash-Shuraym_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'yasser-dosari/r1',
    'ياسر الدوسري',
    'https://server11.mp3quran.net/yasser/',
    'Yasser_Ad-Dussary_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'nasser-qatami/r1',
    'ناصر القطامي',
    'https://server6.mp3quran.net/qtm/',
    'Nasser_Alqatami_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'saad-ghamdi/r1',
    'سعد الغامدي',
    'https://server7.mp3quran.net/s_gmd/',
    'Ghamadi_40kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'mahmoud-banna/r1',
    'محمود علي البنا · مرتل',
    'https://server8.mp3quran.net/bna/',
    'mahmoud_ali_al_banna_32kbps',
    origin: 'مصر',
  ),
  Reciter(
    'muhammad-tablawi/r1',
    'محمد محمود الطبلاوي · مرتل',
    'https://server12.mp3quran.net/tblawi/',
    'Mohammad_al_Tablaway_128kbps',
    origin: 'مصر',
  ),
  Reciter(
    'muhammad-tablawi/r2',
    'محمد محمود الطبلاوي · مجوّد',
    'https://server12.mp3quran.net/tblawi/',
    'Mohammad_al_Tablaway_64kbps',
    origin: 'مصر',
  ),
  Reciter(
    'ahmed-ajmy/r1',
    'أحمد بن علي العجمي',
    'https://server10.mp3quran.net/ajm/',
    'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net',
    origin: 'السعودية',
  ),
  Reciter(
    'abu-bakr-shatri/r1',
    'أبو بكر الشاطري',
    'https://server11.mp3quran.net/shatri/',
    'Abu_Bakr_Ash-Shaatree_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'fares-abbad/r1',
    'فارس عباد',
    'https://server8.mp3quran.net/frs_a/',
    'Fares_Abbad_64kbps',
    origin: 'اليمن',
  ),
  Reciter(
    'ali-hudhaifi/r1',
    'علي الحذيفي',
    'https://server9.mp3quran.net/hthfi/',
    'Hudhaify_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'ali-jaber/r1',
    'علي جابر',
    'https://server11.mp3quran.net/a_jbr/',
    'Ali_Jaber_64kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'muhammad-ayyub/r1',
    'محمد أيوب',
    'https://server8.mp3quran.net/ayyub/',
    'Muhammad_Ayyoub_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'muhammad-jibreel/r1',
    'محمد جبريل',
    'https://server8.mp3quran.net/jbrl/',
    'Muhammad_Jibreel_128kbps',
    origin: 'مصر',
  ),
  Reciter(
    'hani-rifai/r1',
    'هاني الرفاعي',
    'https://server8.mp3quran.net/hani/',
    'Hani_Rifai_192kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'abdullah-juhany/r1',
    'عبد الله عواد الجهني',
    'https://server13.mp3quran.net/jhn/',
    'Abdullaah_3awwaad_Al-Juhaynee_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'abdullah-basfar/r1',
    'عبد الله بصفر',
    'https://server6.mp3quran.net/bsfr/',
    'Abdullah_Basfar_192kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'abdullah-matroud/r1',
    'عبد الله المطرود',
    'https://server8.mp3quran.net/mtrod/',
    'Abdullah_Matroud_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'abdulmuhsin-qasim/r1',
    'عبد المحسن القاسم',
    'https://server8.mp3quran.net/qasm/',
    'Muhsin_Al_Qasim_192kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'salah-bukhatir/r1',
    'صلاح بو خاطر',
    'https://server8.mp3quran.net/bu_khtr/',
    'Salaah_AbdulRahman_Bukhatir_128kbps',
    origin: 'الإمارات',
  ),
  Reciter(
    'salah-budair/r1',
    'صلاح البدير',
    'https://server6.mp3quran.net/s_bud/',
    'Salah_Al_Budair_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'khalid-qahtani/r1',
    'خالد القحطاني',
    'https://server10.mp3quran.net/qht/',
    'Khaalid_Abdullaah_al-Qahtaanee_192kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'ibrahim-akhdar/r1',
    'إبراهيم الأخضر',
    'https://server6.mp3quran.net/akdr/',
    'Ibrahim_Akhdar_32kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'khalifa-tunaiji/r1',
    'خليفة الطنيجي',
    'https://server12.mp3quran.net/tnjy/',
    'khalefa_al_tunaiji_64kbps',
    origin: 'الإمارات',
  ),
  Reciter(
    'ayman-suwaid/r1',
    'أيمن رشدي سويد',
    'https://server15.mp3quran.net/a-rushdi/Almusshaf-Al-Mo-lim/',
    'Ayman_Sowaid_64kbps',
    origin: 'سوريا',
  ),
  Reciter(
    'yasser-salama/r1',
    'ياسر سلامة',
    'https://server12.mp3quran.net/salamah/',
    'Yaser_Salamah_128kbps',
    origin: 'مصر',
  ),
  Reciter(
    'akram-alaqimy/r1',
    'أكرم العلاقمي',
    'https://server9.mp3quran.net/akrm/',
    'Akram_AlAlaqimy_128kbps',
    origin: 'مصر',
  ),
  Reciter(
    'sahl-yassin/r1',
    'سهل ياسين',
    'https://server6.mp3quran.net/shl/',
    'Sahl_Yassin_128kbps',
    origin: 'السعودية',
  ),
  Reciter(
    'abdulaziz-turki/r1',
    'عبدالعزيز التركي',
    // T-49: mp3quran moshaf 282, Hafs, 114/114 (HEAD 200 audio/mpeg) +
    // published ayah timings (api/v3/ayat_timing read=282) → ayah by ayah
    'https://cdn.mp3quran.net/audio/abdulaziz-turki/r1/',
    '',
    origin: 'السعودية',
  ),
  Reciter(
    'salman-mutairi/r1',
    'سلمان المطيري',
    // T-49: archive.org/details/salman-obaid-al-mutairi, Hafs, 114/114
    // (HEAD 200 audio/mpeg); no ayah files or timings anywhere → whole surah
    'https://archive.org/download/salman-obaid-al-mutairi/',
    '',
    origin: 'الكويت',
  ),
];

/// T-44: reciters whose whole-surah files have mp3quran's ayah timings
/// (`/api/v3/ayat_timing`, same files as [Reciter.server]; all 114 surahs checked:
/// every ayah present and in order). Bundled in assets/quran/ayat_timing.json.
const timedReciters = {
  'ahmad-deeban/r1',
  'bandar-baleela/r1',
  'abdulrahman-majed/r1',
  'haitham-dukhain/r1',
  'anas-emadi/r1',
  'abdulaziz-turki/r1',
};

/// The bundled ayah timings: for each surah, the start (ms) of every ayah plus
/// the end of the last one.
class AyahTiming {
  static Map<String, dynamic>? _all;
  static Future<void>? _loading;
  static Future<void> load() => _loading ??= () async {
    try {
      _all = jsonDecode(
        await rootBundle.loadString('assets/quran/ayat_timing.json'),
      ) as Map<String, dynamic>;
    } catch (_) {
      _all = const {};
    }
  }();

  static List<int>? of(String reciter, int surah) {
    final r = _all?[reciter];
    if (r is! Map) return null;
    final l = r['$surah'];
    if (l is! List || l.length < 2) return null;
    return [for (final e in l) (e as num).toInt()];
  }

  /// The ayah playing at [ms] in [t] (1-based).
  static int ayahAt(List<int> t, int ms) {
    var a = 1;
    while (a < t.length - 1 && ms >= t[a]) {
      a++;
    }
    return a;
  }
}

Reciter reciterById(String id) =>
    reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);
String _p3(int n) => n.toString().padLeft(3, '0');
String surahUrl(Reciter r, int n) {
  if (r.server.endsWith('.mp3')) return r.server;
  final s = r.resolveSurah(n);
  final f = r.files[s];
  // T-38: a surah may come from a second verified source (absolute URL)
  if (f != null && f.startsWith('https://')) return f;
  return '${r.server}${f ?? '${_p3(s)}.mp3'}';
}

/// [Reciter.everyAyah] is an everyayah.com folder, or (T-43) a full https base
/// of another verified per-ayah collection named `SSSAAA.mp3`.
String ayahUrl(Reciter r, int s, int a) => r.everyAyah.isEmpty
    ? surahUrl(r, s)
    : r.everyAyah.startsWith('https://')
    ? '${r.everyAyah}${_p3(s)}${_p3(a)}.mp3'
    : 'https://everyayah.com/data/${r.everyAyah}/${_p3(s)}${_p3(a)}.mp3';
String _reciteKey(Reciter r, int s, int a) => r.everyAyah.isEmpty
    ? 'surah_${r.id}_${r.resolveSurah(s)}'
    : 'ayah_${r.id}_${s}_$a';

/// Tracks in-flight first-listen downloads so any audio played once is saved locally forever without duplicate requests.
class AudioCache {
  static final progress = ValueNotifier<Map<String, double>>({});
  static final Map<String, Future<File?>> _inflight = {};

  static bool isDownloading(String key) => _inflight.containsKey(key);

  static Future<File?> ensureCached(
    String key,
    String url, {
    void Function(double)? onProgress,
  }) {
    final existing = _inflight[key];
    if (existing != null) return existing;
    final fut = _run(key, url, onProgress: onProgress);
    _inflight[key] = fut;
    fut.whenComplete(() {
      _inflight.remove(key);
      final next = Map<String, double>.from(progress.value)..remove(key);
      progress.value = next;
    });
    return fut;
  }

  static Future<File?> _run(
    String key,
    String url, {
    void Function(double)? onProgress,
  }) async {
    final f = await localFile(key);
    if (await f.exists() && await f.length() > 256) {
      onProgress?.call(1.0);
      return f;
    }
    progress.value = {...progress.value, key: 0.01};
    return download(
      key,
      url,
      progress: (p) {
        progress.value = {...progress.value, key: p};
        onProgress?.call(p);
      },
    );
  }
}

/// One shared player for recitation and dua audio, so only one thing plays at a time.
/// Automatically downloads & caches any audio file the first time the user listens to it.
class Listen {
  static final player = AudioPlayer();
  static final now = ValueNotifier<String?>(null); // key of what's playing
  static bool _wired = false;

  static Future<void> toggle(String key, String url) async {
    await QuranRadio.I.stop();
    if (Recitation.I.playing) await Recitation.I.stop();
    if (!_wired) {
      _wired = true;
      player.onPlayerComplete.listen((_) => now.value = null);
    }
    if (now.value == key) {
      await player.stop();
      now.value = null;
      return;
    }
    now.value = key;
    try {
      if (kIsWeb) {
        // The browser has no app storage: stream straight from the source.
        await player.play(UrlSource(url));
        return;
      }
      final local = await localFile(key);
      if (await local.exists() && await local.length() > 256) {
        await player.play(DeviceFileSource(local.path));
      } else {
        // Stream immediately AND cache to device storage on first listen
        unawaited(AudioCache.ensureCached(key, url));
        await player.play(UrlSource(url));
      }
    } catch (_) {
      now.value = null;
    }
  }

  static Future<void> stop() async {
    await player.stop();
    now.value = null;
  }
}

/// Ayah-by-ayah recitation: plays a queue of ayat, exposes the one being read (for highlighting),
/// can repeat the current ayah, and uses downloaded files when present (offline).
/// T-79: a passage repeated to memorize it, from one ayah to another.
class RangeLoop {
  const RangeLoop(
    this.surah,
    this.from,
    this.to, {
    this.times = 5,
    this.echo = false,
  }) : assert(from <= to);
  final int surah, from, to;

  /// How many rounds; 0 goes on until it is stopped.
  final int times;

  /// A silence as long as each ayah after it, to say it back.
  final bool echo;
}

class Recitation extends ChangeNotifier {
  static final I = Recitation._();
  Recitation._() {
    _p.onPlayerComplete.listen((_) => _next());
    // Position ticks ~5×/s while reciting. They go to [tick] only, so just the progress line
    // and time labels repaint, not the whole blurred player bar and everything listening here.
    _p.onPositionChanged.listen((value) {
      position = value;
      if (_timing != null) _followTiming(value);
    });
    _p.onDurationChanged.listen((value) {
      duration = value;
      notifyListeners();
    });
    // Warm the native player before the first tap so the first recitation does not pay
    // the platform-channel/player initialization cost.
    unawaited(_p.setReleaseMode(ReleaseMode.stop).catchError((Object _) {}));
  }
  final _p = AudioPlayer();

  /// Playback position; listen to this (not the whole [Recitation]) for progress UI.
  final tick = ValueNotifier<Duration>(Duration.zero);
  Duration get position => tick.value;
  set position(Duration v) => tick.value = v;
  Duration duration = Duration.zero;
  int _trackGeneration = 0;

  // T-44: ayah timings of the surah file playing now (timed reciters only)
  List<int>? _timing;
  int _timedSurah = 0;
  DateTime _seekUntil = DateTime(0);
  bool _advancing = false;
  List<(int, int)> queue = [];
  int index = -1;
  bool repeatAyah = false;

  /// The passage being repeated, or null, and its round (from 1).
  RangeLoop? loop;
  int round = 1;

  // the silence after an ayah: what comes after it, while it lasts or is held
  Timer? _gapT;
  VoidCallback? _afterGap;

  /// True in the silence that leaves room to say the ayah back.
  bool get echoing => _afterGap != null;

  void _dropGap() {
    _gapT?.cancel();
    _gapT = null;
    _afterGap = null;
  }

  /// Runs [then] after a silence as long as [ayah], or at once without echo.
  void _echo(Duration ayah, VoidCallback then) {
    _dropGap();
    if (!(loop?.echo ?? false) || ayah <= Duration.zero) {
      then();
      return;
    }
    _afterGap = then;
    _gapT = Timer(ayah * (1 / speed), _endGap);
    notifyListeners();
  }

  void _endGap() {
    final then = _afterGap;
    _dropGap();
    then?.call();
  }

  /// Repeats [l] with [reciter]; false when he has no ayah-by-ayah recording.
  Future<bool> startLoop(RangeLoop l, String reciter) async {
    final r = reciterById(reciter);
    if (!r.byAyah) return false;
    repeatAyah = false;
    await start(
      [for (var a = l.from; a <= l.to; a++) (l.surah, a)],
      reciter,
      loop: l,
    );
    return playing;
  }

  /// Another round of the passage? Moves back to its first ayah if so.
  bool _again() {
    final l = loop;
    if (l == null || sleepEndOfSurah) return false;
    if (l.times > 0 && round >= l.times) return false;
    round++;
    index = 0;
    return true;
  }

  String reciterId = reciters.first.id;
  double speed = 1.0;
  static const speeds = [0.75, 1.0, 1.25, 1.5];

  // ---- sleep timer: fades out over the last 10 seconds, or stops at the end of the surah ----
  DateTime? sleepAt;
  bool sleepEndOfSurah = false;
  Timer? _sleepT;
  bool get sleepOn => sleepAt != null || sleepEndOfSurah;

  /// Minutes left on the sleep timer (rounded up), or null.
  int? get sleepMinutes => sleepAt == null
      ? null
      : (sleepAt!.difference(DateTime.now()).inSeconds / 60).ceil().clamp(
          0,
          999,
        );

  void setSleep(Duration? d, {bool endOfSurah = false}) {
    _sleepT?.cancel();
    sleepAt = d == null ? null : DateTime.now().add(d);
    sleepEndOfSurah = endOfSurah;
    _p.setVolume(1);
    if (sleepAt != null) {
      var lastMin = sleepMinutes;
      _sleepT = Timer.periodic(const Duration(seconds: 1), (_) async {
        final left = sleepAt!.difference(DateTime.now()).inMilliseconds / 1000;
        if (left <= 0) {
          await stop();
          return;
        }
        if (left <= 10) await _p.setVolume((left / 10).clamp(0.0, 1.0));
        if (sleepMinutes != lastMin) {
          lastMin = sleepMinutes;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  /// Cycles the playback speed (0.75x → 1x → 1.25x → 1.5x).
  Future<void> cycleSpeed() async {
    speed = speeds[(speeds.indexOf(speed) + 1) % speeds.length];
    notifyListeners();
    try {
      await _p.setPlaybackRate(speed);
    } catch (_) {}
  }

  /// Jumps to the previous (-1) or next (+1) ayah (or surah when surah-only reciter) in the queue.
  Future<void> skip(int d) async {
    if (!playing) return;
    final held = echoing;
    _dropGap();
    final r = reciterById(reciterId);
    int i;
    if (!r.byAyah) {
      final curS = queue[index].$1;
      if (d > 0) {
        i = index;
        while (i < queue.length && queue[i].$1 == curS) {
          i++;
        }
        if (i >= queue.length) return;
      } else {
        var k = index - 1;
        while (k >= 0 && queue[k].$1 == curS) {
          k--;
        }
        if (k < 0) {
          i = 0;
        } else {
          final prevS = queue[k].$1;
          while (k > 0 && queue[k - 1].$1 == prevS) {
            k--;
          }
          i = k;
        }
      }
    } else {
      i = (index + d).clamp(0, queue.length - 1);
      if (i == index && !held) return;
    }
    final c = queue[i];
    if (r.timed && _timing != null && c.$1 == _timedSurah) {
      // same surah file: jump inside it instead of reloading
      index = i;
      _advancing = false;
      notifyListeners();
      await _seekAyah(c.$2);
      if (held) await _p.resume();
      return;
    }
    index = i;
    notifyListeners();
    await _play();
  }

  (int, int)? get current =>
      index >= 0 && index < queue.length ? queue[index] : null;
  bool get playing => current != null;
  bool get paused => echoing ? _gapT == null : _p.state == PlayerState.paused;

  Future<void> togglePause() async {
    if (!playing) return;
    if (echoing) {
      if (_gapT == null) {
        _endGap(); // held during the silence: straight on to the next ayah
      } else {
        _gapT?.cancel();
        _gapT = null;
      }
      notifyListeners();
      return;
    }
    if (paused) {
      await _p.resume();
    } else {
      await _p.pause();
    }
    notifyListeners();
  }

  /// Seeks within the currently playing recitation track.
  Future<void> seek(Duration value) async {
    if (!playing || duration <= Duration.zero) return;
    final held = echoing;
    if (held) {
      _dropGap();
      _advancing = false;
    }
    final target = Duration(
      microseconds: value.inMicroseconds
          .clamp(0, duration.inMicroseconds)
          .toInt(),
    );
    _seekUntil = DateTime.now().add(const Duration(milliseconds: 600));
    await _p.seek(target);
    position = target;
    final t = _timing;
    final c = current;
    if (t != null && c != null && c.$1 == _timedSurah) {
      final a = AyahTiming.ayahAt(t, target.inMilliseconds);
      final k = queue.indexWhere((q) => q.$1 == c.$1 && q.$2 == a);
      if (k >= 0) index = k;
    }
    if (held) await _p.resume();
    notifyListeners();
  }

  /// T-44: moves inside the surah file to ayah [a] (timed reciters).
  Future<void> _seekAyah(int a) async {
    final t = _timing;
    if (t == null || a < 1 || a > t.length - 1) return;
    // ayah 1 starts from the top, with the isti'adha / basmala before it
    final target = Duration(milliseconds: a == 1 ? 0 : t[a - 1]);
    _seekUntil = DateTime.now().add(const Duration(milliseconds: 700));
    for (var i = 0; i < 12; i++) {
      try {
        await _p.seek(target);
        position = target;
        return;
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  /// T-44: follows the recitation ayah by ayah inside a timed surah file —
  /// moves the highlight, repeats the ayah, or leaves when the queue ends.
  void _followTiming(Duration v) {
    final t = _timing;
    final c = current;
    if (t == null || c == null || c.$1 != _timedSurah || _advancing) return;
    if (DateTime.now().isBefore(_seekUntil)) return;
    final a = c.$2;
    if (a >= t.length - 1) return; // last ayah: the file's end takes over
    if (v.inMilliseconds < t[a]) return; // still inside this ayah
    if (repeatAyah) {
      unawaited(_seekAyah(a));
      return;
    }
    if (loop != null) {
      _loopTiming(t, a);
      return;
    }
    final nx = index + 1 < queue.length ? queue[index + 1] : null;
    if (nx != null && nx.$1 == c.$1 && nx.$2 == a + 1) {
      index++;
      notifyListeners();
      return;
    }
    // the queue (a page, or a range) ends here or continues elsewhere
    _advancing = true;
    if (nx == null || (sleepEndOfSurah && nx.$1 != c.$1)) {
      unawaited(stop().whenComplete(() => _advancing = false));
      return;
    }
    index++;
    notifyListeners();
    unawaited(_play().whenComplete(() => _advancing = false));
  }

  /// The end of ayah [a] while a passage repeats inside a surah file.
  void _loopTiming(List<int> t, int a) {
    final echo = loop!.echo;
    if (!echo && index + 1 < queue.length) {
      index++;
      notifyListeners();
      return;
    }
    _advancing = true;
    if (echo) unawaited(_p.pause());
    _echo(Duration(milliseconds: t[a] - (a == 1 ? 0 : t[a - 1])), () async {
      if (index + 1 < queue.length) {
        index++;
      } else if (!_again()) {
        await stop();
        _advancing = false;
        return;
      }
      notifyListeners();
      await _seekAyah(queue[index].$2);
      if (echo) await _p.resume();
      _advancing = false;
    });
  }

  /// T-36: set when a play request hits a surah the reciter never recorded
  /// (reciter name, surah number); the app shows a warning and plays nothing.
  final gap = ValueNotifier<(String, int)?>(null);

  /// The surah on screen in a reader (for the reciter picker's warnings).
  int? viewingSurah;

  Future<void> start(
    List<(int, int)> ayat,
    String reciter, {
    int from = 0,
    RangeLoop? loop,
  }) async {
    final rec = reciterById(reciter);
    if (ayat.isNotEmpty) {
      final first = ayat[from.clamp(0, ayat.length - 1)].$1;
      if (!rec.has(first)) {
        gap.value = (rec.name, first);
        if (playing) await stop();
        return;
      }
    }
    await Listen.stop();
    await QuranRadio.I.stop();
    _dropGap();
    _advancing = false;
    this.loop = rec.byAyah ? loop : null;
    round = 1;
    queue = ayat;
    reciterId = reciter;
    index = from;
    notifyListeners();
    await _play();
  }

  Future<void> _play() async {
    final c = current;
    if (c == null) return;
    final generation = ++_trackGeneration;
    position = Duration.zero;
    duration = Duration.zero;
    final r = reciterById(reciterId);
    if (!r.has(c.$1)) {
      // a page / queue crossed into a surah this reciter didn't record
      gap.value = (r.name, c.$1);
      await stop();
      return;
    }
    final key = _reciteKey(r, c.$1, c.$2);
    final stream = r.hasEveryAyah ? ayahUrl(r, c.$1, c.$2) : surahUrl(r, c.$1);
    if (r.timed) {
      await AyahTiming.load();
      _timing = AyahTiming.of(r.id, c.$1);
      _timedSurah = c.$1;
    } else {
      _timing = null;
      _timedSurah = 0;
    }
    if (kIsWeb) {
      // Browser PWA: stream every ayah directly (no device storage to cache into).
      try {
        await _p.stop();
        await _p.play(UrlSource(stream));
        if (_timing != null && c.$2 > 1) await _seekAyah(c.$2);
        unawaited(_readTrackDuration(generation));
        if (speed != 1.0) await _p.setPlaybackRate(speed);
      } catch (_) {
        await stop();
      }
      return;
    }
    final fileFuture = localFile(key);
    try {
      await _p.stop();
      final f = await fileFuture;
      final cached = await f.exists() && await f.length() > 256;
      if (cached) {
        await _p.play(DeviceFileSource(f.path));
      } else {
        // First time user listens to this ayah/surah: play immediately AND save locally for offline reuse
        unawaited(AudioCache.ensureCached(key, stream));
        await _p.play(UrlSource(stream));
      }
      // T-44: a timed reciter starts at the chosen ayah inside the surah file
      if (_timing != null && c.$2 > 1) await _seekAyah(c.$2);
      unawaited(_readTrackDuration(generation));
      if (speed != 1.0) await _p.setPlaybackRate(speed);
      // Pre-cache the upcoming ayah on first listen so continuous playback becomes 100% offline & gapless
      if (r.hasEveryAyah && index + 1 < queue.length) {
        final nx = queue[index + 1];
        final nxKey = _reciteKey(r, nx.$1, nx.$2);
        unawaited(AudioCache.ensureCached(nxKey, ayahUrl(r, nx.$1, nx.$2)));
      }
    } catch (_) {
      await stop();
    }
  }

  Future<void> _readTrackDuration(int generation) async {
    for (var attempt = 0; attempt < 16; attempt++) {
      if (generation != _trackGeneration || !playing) return;
      try {
        final value = await _p.getDuration();
        if (value != null && value > Duration.zero) {
          duration = value;
          notifyListeners();
          return;
        }
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  void _next() {
    if (!playing || echoing) return;
    final c = current!;
    final r = reciterById(reciterId);
    if (loop != null && !repeatAyah) {
      // the file of an ayah ended (or of the surah, at its last ayah)
      final t = _timing;
      final whole = duration > position ? duration : position;
      _echo(
        t == null ? whole : whole - Duration(milliseconds: t[c.$2 - 1]),
        () {
          if (index + 1 < queue.length) {
            index++;
          } else if (!_again()) {
            stop();
            return;
          }
          notifyListeners();
          _play();
        },
      );
      return;
    }
    if (r.timed && _timing != null && repeatAyah) {
      _play(); // repeat the last ayah: reload and jump back to it
      return;
    }
    if (!r.hasEveryAyah) {
      if (sleepEndOfSurah && !repeatAyah) {
        stop();
        return;
      }
      if (!repeatAyah) {
        while (index < queue.length && queue[index].$1 == c.$1) {
          index++;
        }
      }
      notifyListeners();
      if (playing) {
        _play();
      } else {
        stop();
      }
      return;
    }
    if (sleepEndOfSurah && !repeatAyah) {
      final nx = index + 1 < queue.length ? queue[index + 1] : null;
      if (nx == null || nx.$1 != c.$1) {
        stop();
        return;
      }
    }
    if (!repeatAyah) index++;
    notifyListeners();
    if (playing) {
      _play();
    } else {
      stop();
    }
  }

  void toggleRepeat() {
    repeatAyah = !repeatAyah;
    notifyListeners();
  }

  /// No repeat at all; a passage goes on to its end once, then rests.
  void clearRepeat() {
    repeatAyah = false;
    loop = null;
    round = 1;
    notifyListeners();
  }

  Future<void> stop() async {
    _sleepT?.cancel();
    sleepAt = null;
    sleepEndOfSurah = false;
    _dropGap();
    loop = null;
    round = 1;
    _trackGeneration++;
    _timing = null;
    _timedSurah = 0;
    await _p.stop();
    await _p.setVolume(1);
    position = Duration.zero;
    duration = Duration.zero;
    index = -1;
    queue = [];
    notifyListeners();
  }

  @visibleForTesting
  void debugEnded() => _next();

  @visibleForTesting
  void debugAt(Duration v) {
    position = v;
    _seekUntil = DateTime(0);
    if (_timing != null) _followTiming(v);
  }

  /// Downloads every ayah (or the full surah MP3 for surah-only reciters) for offline listening.
  static Future<bool> downloadSurah(
    String reciter,
    int surah,
    int count,
    void Function(double) progress,
  ) async {
    final r = reciterById(reciter);
    if (!r.has(surah)) return false;
    if (!r.hasEveryAyah) {
      final key = _reciteKey(r, surah, 1);
      if (!await (await localFile(key)).exists()) {
        if (await download(key, surahUrl(r, surah), progress: progress) ==
            null) {
          return false;
        }
      }
      progress(1.0);
      return true;
    }
    for (var a = 1; a <= count; a++) {
      final key = 'ayah_${r.id}_${surah}_$a';
      if (!await (await localFile(key)).exists()) {
        if (await download(key, ayahUrl(r, surah, a)) == null) return false;
      }
      progress(a / count);
    }
    return true;
  }

  static Future<bool> isDownloaded(String reciter, int surah, int count) async {
    if (kIsWeb) return false; // a browser has no folder of ours to look in
    final r = reciterById(reciter);
    return (await localFile(_reciteKey(r, surah, count))).exists();
  }
}

Future<Directory> _dir(String sub) async {
  final d = Directory('${(await getApplicationSupportDirectory()).path}/$sub');
  if (!await d.exists()) await d.create(recursive: true);
  return d;
}

Future<File> localFile(String key) async => File(
  '${(await _dir('audio')).path}/${key.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_')}.mp3',
);

/// How long a download may go without receiving anything before it fails.
@visibleForTesting
Duration downloadStall = const Duration(seconds: 45);

/// Downloads [url] atomically into the app's storage (.part -> .mp3); reports 0..1 progress.
Future<File?> download(
  String key,
  String url, {
  void Function(double)? progress,
}) async {
  final f = await localFile(key);
  final part = File('${f.path}.${DateTime.now().microsecondsSinceEpoch}.part');
  final client = http.Client();
  try {
    await _dropStaleParts(f.parent);
    final req = await client
        .send(
          http.Request('GET', Uri.parse(url))
            ..headers['User-Agent'] = 'Mozilla/5.0 AWBAH/1.2.1',
        )
        .timeout(downloadStall);
    if (req.statusCode != 200 && req.statusCode != 206) return null;
    // a server's "not found" page answered with 200 is not a recitation
    if ((req.headers['content-type'] ?? '').startsWith('text/html')) {
      return null;
    }
    final total = req.contentLength ?? 0;
    final sink = part.openWrite();
    var got = 0;
    try {
      await for (final chunk in req.stream.timeout(downloadStall)) {
        sink.add(chunk);
        got += chunk.length;
        if (total > 0) progress?.call(got / total);
      }
    } finally {
      await sink.close();
    }
    if (got < 256) {
      if (await part.exists()) await part.delete();
      return null;
    }
    await part.rename(f.path);
    progress?.call(1.0);
    return f;
  } catch (_) {
    try {
      if (await part.exists()) await part.delete();
    } catch (_) {}
    return null;
  } finally {
    client.close();
  }
}

/// Removes half downloads left behind when the app was closed mid-download.
Future<void> _dropStaleParts(Directory d) async {
  final old = DateTime.now().subtract(const Duration(days: 1));
  try {
    await for (final e in d.list()) {
      if (e is File &&
          e.path.endsWith('.part') &&
          (await e.lastModified()).isBefore(old)) {
        await e.delete();
      }
    }
  } catch (_) {} // cleaning up must never stop a download
}

/// Native helpers (MainActivity): a content:// URI the system can play as a notification sound.
class NativeFiles {
  static const _ch = MethodChannel('awbah/files');
  static Future<String?> soundUri(String path) async {
    try {
      return await _ch.invokeMethod<String>('soundUri', {'path': path});
    } catch (_) {
      return null;
    }
  }

  /// Copies a bundled raw sound to a playable file (for previews in the app).
  static Future<String?> rawFile(String name) async {
    try {
      return await _ch.invokeMethod<String>('rawFile', {'name': name});
    } catch (_) {
      return null;
    }
  }

  /// Sets the theme of every home-screen widget (0 OLED, 1 Crystal, 2 Clear, 3 Sky).
  static Future<void> widgetTheme(int t) async {
    try {
      await _ch.invokeMethod('widgetTheme', {'t': t});
    } catch (_) {}
  }

  /// Pushes the upcoming prayers to the home-screen widget (JSON list of {n: name, t: epochMillis}).
  static Future<void> updateWidget(String json) async {
    try {
      await _ch.invokeMethod('widget', {'data': json});
    } catch (_) {}
  }

  static AudioPlayer? _chimePlayer;
  static StreamSubscription<void>? _chimeSub;
  static bool _webChimeArmed = false;

  static void _webChimeOnFirstGesture() {
    if (_webChimeArmed) return;
    _webChimeArmed = true;
    late final PointerRoute route;
    route = (PointerEvent e) {
      if (e is! PointerDownEvent) return;
      GestureBinding.instance.pointerRouter.removeGlobalRoute(route);
      final player = AudioPlayer();
      _chimePlayer = player;
      _chimeSub = player.onPlayerComplete.listen((_) {
        if (identical(_chimePlayer, player)) _chimePlayer = null;
        player.dispose();
      });
      player
          .play(UrlSource('/sounds/intro_basmala.mp3'), volume: 0.85)
          .catchError((_) {});
    };
    GestureBinding.instance.pointerRouter.addGlobalRoute(route);
  }

  /// The app-open basmala, Minshawi (res/raw/intro_basmala). The native side plays it only when the ringer is on.
  static Future<void> chime() async {
    String? nativeResult;
    try {
      nativeResult = await _ch.invokeMethod<String>('chime');
    } catch (_) {}
    if (nativeResult == 'played' || nativeResult == 'silent') return;
    if (kIsWeb) {
      // Browsers block sound until the user interacts, so on the web the
      // opening basmala waits for the first tap or key (self-hosted file).
      _webChimeOnFirstGesture();
      return;
    }

    // The historical raw asset was absent from some builds. Cache Minshawi's first ayah once;
    // it is the basmala, and later app openings can play it without a network connection.
    await _chimeSub?.cancel();
    _chimeSub = null;
    await _chimePlayer?.dispose();
    final player = AudioPlayer();
    _chimePlayer = player;
    final file = File(
      '${(await getApplicationSupportDirectory()).path}/intro-basmala.mp3',
    );
    try {
      if (!await file.exists() || await file.length() < 1024) {
        final response = await http
            .get(
              Uri.parse(
                'https://everyayah.com/data/Minshawy_Murattal_128kbps/001001.mp3',
              ),
            )
            .timeout(const Duration(seconds: 8));
        if (response.statusCode != 200 || response.bodyBytes.length < 1024) {
          if (identical(_chimePlayer, player)) _chimePlayer = null;
          await player.dispose();
          return;
        }
        await file.writeAsBytes(response.bodyBytes, flush: true);
      }
      await player.setReleaseMode(ReleaseMode.stop);
      _chimeSub = player.onPlayerComplete.listen((_) {
        if (identical(_chimePlayer, player)) _chimePlayer = null;
        player.dispose();
      });
      await player.play(DeviceFileSource(file.path));
    } catch (_) {
      if (identical(_chimePlayer, player)) _chimePlayer = null;
      await player.dispose();
    }
  }

  static Future<void> openAutostart() async {
    try {
      await _ch.invokeMethod('autostart');
    } catch (_) {}
  }
}

/// Hisn al-Muslim chapter audio from hisnmuslim.com, matched to our chapters by their titles.
class HisnAudio {
  static List<(String, String)>? _doors;

  static Future<String?> urlFor(String chapterTitle) async {
    try {
      if (_doors == null) {
        final r = await http
            .get(Uri.parse('https://www.hisnmuslim.com/api/ar/husn_ar.json'))
            .timeout(const Duration(seconds: 12));
        final j = jsonDecode(
          utf8.decode(r.bodyBytes).replaceFirst('﻿', ''),
        ) as Map<String, dynamic>;
        _doors = [
          for (final d in (j.values.first as List))
            (
              d['TITLE'] as String,
              (d['AUDIO_URL'] as String).replaceFirst('http://', 'https://'),
            ),
        ];
      }
      String norm(String s) => s
          .replaceAll(RegExp('[أإآ]'), 'ا')
          .replaceAll('ة', 'ه')
          .replaceAll('ى', 'ي');
      final words = norm(chapterTitle)
          .split(' ')
          .where(
            (w) =>
                w.length > 2 && w != 'الاذكار' && w != 'اذكار' && w != 'دعاء',
          )
          .toList();
      (String, String)? best;
      var score = 0;
      for (final d in _doors!) {
        final t = norm(d.$1);
        final s = words
            .where((w) => t.contains(w.replaceFirst('ال', '')))
            .length;
        if (s > score) {
          score = s;
          best = d;
        }
      }
      return best?.$2;
    } catch (_) {
      return null;
    }
  }
}
