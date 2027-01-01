import 'days.dart';
import 'l10n.dart';

/// T-111: the best-known religious feast days of the non-Muslims of the country
/// the user lives in, and what scholars say about them. A feast is only named
/// and dated here: never celebrated, never mocked.
enum NeighbourFeast {
  christmas,
  easter,
  diwali;

  String get name => switch (this) {
    christmas => L10n.tr(
      'عيد الميلاد عند المسيحيين',
      'Christmas, a Christian feast',
    ),
    easter => L10n.tr('عيد القيامة عند المسيحيين', 'Easter, a Christian feast'),
    diwali => L10n.tr('ديوالي عند الهندوس', 'Diwali, a Hindu feast'),
  };
}

/// Which calendar the country's Christians mostly keep.
enum _Custom {
  /// 25 December, Easter of the West
  western,

  /// 7 January, Eastern Easter: Egypt, Ethiopia, Russia, Serbia…
  julian,

  /// 25 December, Eastern Easter: Greece, Romania, Jordan, Syria…
  mixed,
  hindu,
}

const _julian = {
  'Africa/Cairo', 'Egypt', 'Africa/Khartoum', 'Africa/Addis_Ababa', //
  'Africa/Asmara', 'Africa/Asmera', 'Europe/Belgrade', 'Europe/Podgorica',
  'Europe/Skopje', 'Europe/Minsk', 'Europe/Moscow', 'Europe/Samara',
  'Europe/Volgograd', 'Europe/Saratov', 'Europe/Ulyanovsk',
  'Europe/Astrakhan', 'Europe/Kirov', 'Europe/Kaliningrad',
  'Asia/Tbilisi', 'Asia/Almaty', 'Asia/Yekaterinburg', 'Asia/Omsk',
  'Asia/Novosibirsk', 'Asia/Barnaul', 'Asia/Tomsk', 'Asia/Novokuznetsk',
  'Asia/Krasnoyarsk', 'Asia/Irkutsk', 'Asia/Chita', 'Asia/Yakutsk',
  'Asia/Khandyga', 'Asia/Vladivostok', 'Asia/Ust-Nera', 'Asia/Magadan',
  'Asia/Sakhalin', 'Asia/Srednekolymsk', 'Asia/Kamchatka', 'Asia/Anadyr',
};

const _mixed = {
  'Europe/Athens', 'Europe/Bucharest', 'Europe/Sofia', 'Europe/Kyiv', //
  'Europe/Kiev', 'Asia/Nicosia', 'Europe/Nicosia', 'Asia/Famagusta',
  'Asia/Amman', 'Asia/Damascus', 'Asia/Jerusalem', 'Asia/Hebron',
  'Asia/Gaza',
};

const _hindu = {
  'Asia/Kolkata', 'Asia/Calcutta', 'Asia/Kathmandu', 'Asia/Katmandu', //
  'Indian/Mauritius', 'Pacific/Fiji',
};

const _western = {
  'Asia/Beirut', 'Asia/Baghdad', 'Asia/Manila', 'Asia/Singapore', //
  'Asia/Hong_Kong', 'Asia/Seoul', 'Asia/Jakarta', 'Asia/Makassar',
  'Asia/Jayapura', 'Asia/Pontianak', 'Asia/Kuala_Lumpur', 'Asia/Kuching',
  'Asia/Dili', 'Africa/Lagos', 'Africa/Accra', 'Africa/Abidjan',
  'Africa/Nairobi', 'Africa/Kampala', 'Africa/Dar_es_Salaam',
  'Africa/Kigali', 'Africa/Bujumbura', 'Africa/Juba', 'Africa/Luanda',
  'Africa/Kinshasa', 'Africa/Lubumbashi', 'Africa/Brazzaville',
  'Africa/Libreville', 'Africa/Malabo', 'Africa/Douala', 'Africa/Bangui',
  'Africa/Lusaka', 'Africa/Harare', 'Africa/Blantyre', 'Africa/Maputo',
  'Africa/Gaborone', 'Africa/Windhoek', 'Africa/Johannesburg',
  'Africa/Maseru', 'Africa/Mbabane', 'Africa/Lome', 'Africa/Porto-Novo',
  'Africa/Ouagadougou', 'Africa/Monrovia', 'Indian/Antananarivo',
  'Indian/Mahe', 'Indian/Reunion',
};

_Custom? _customOf(String zone) {
  if (_julian.contains(zone)) return _Custom.julian;
  if (_mixed.contains(zone)) return _Custom.mixed;
  if (_hindu.contains(zone)) return _Custom.hindu;
  if (_western.contains(zone)) return _Custom.western;
  if (zone == 'Europe/Istanbul') return null; // no public feast of this kind
  final area = zone.split('/').first;
  return zone.contains('/') &&
          const {
            'Europe',
            'America',
            'Australia',
            'Pacific',
            'Atlantic',
          }.contains(area)
      ? _Custom.western
      : null;
}

/// Diwali follows the moon of New Delhi, so it is a list. 2030 is left out: its
/// sources differ by a day.
final _diwali = {
  2027: DateTime(2027, 10, 29),
  2028: DateTime(2028, 10, 17),
  2029: DateTime(2029, 11, 5),
  2031: DateTime(2031, 11, 14),
  2032: DateTime(2032, 11, 2),
};

/// Easter Sunday: [eastern] is the Julian reckoning, given in today's calendar.
DateTime easterOf(int y, {required bool eastern}) {
  if (eastern) {
    final d = (19 * (y % 19) + 15) % 30;
    final e = (2 * (y % 4) + 4 * (y % 7) - d + 34) % 7;
    final m = (d + e + 114) ~/ 31, day = (d + e + 114) % 31 + 1;
    final shift = y ~/ 100 - y ~/ 400 - 2; // Julian → Gregorian days
    return DateTime(y, m, day + shift);
  }
  final a = y % 19, b = y ~/ 100, c = y % 100;
  final h = (19 * a + b - b ~/ 4 - (b - (b + 8) ~/ 25 + 1) ~/ 3 + 15) % 30;
  final l = (32 + 2 * (b % 4) + 2 * (c ~/ 4) - h - c % 4) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final n = h + l - 7 * m + 114;
  return DateTime(y, n ~/ 31, n % 31 + 1);
}

/// The feast on that calendar day in the place with this time zone, if any.
NeighbourFeast? neighbourFeastOn(DateTime day, String? zone) {
  final custom = zone == null ? null : _customOf(zone);
  if (custom == null) return null;
  bool on(DateTime? d) => d != null && daysBetween(d, day) == 0;
  if (custom == _Custom.hindu) {
    return on(_diwali[day.year]) ? NeighbourFeast.diwali : null;
  }
  final christmas = custom == _Custom.julian
      ? DateTime(day.year, 1, 7)
      : DateTime(day.year, 12, 25);
  if (on(christmas)) return NeighbourFeast.christmas;
  return on(easterOf(day.year, eastern: custom != _Custom.western))
      ? NeighbourFeast.easter
      : null;
}

/// Shown from the day before. Returns the feast and how many days are left.
(NeighbourFeast, int)? neighbourFeastNear(DateTime now, String? zone) {
  for (final d in const [0, 1]) {
    final f = neighbourFeastOn(now.plusDays(d), zone);
    if (f != null) return (f, d);
  }
  return null;
}

/// Surah Al-Mumtahanah 8, exactly as in the bundled Mushaf (a test compares).
const birrAyah =
    'لَّا يَنۡهَىٰكُمُ ٱللَّهُ عَنِ ٱلَّذِينَ لَمۡ يُقَٰتِلُوكُمۡ فِي ٱلدِّينِ وَلَمۡ يُخۡرِجُوكُم مِّن دِيَٰرِكُمۡ أَن تَبَرُّوهُمۡ وَتُقۡسِطُوٓاْ إِلَيۡهِمۡۚ إِنَّ ٱللَّهَ يُحِبُّ ٱلۡمُقۡسِطِينَ';

/// What the religion says, in three short points: what is agreed first, then
/// the one question scholars differ on, with both sides named.
List<(String icon, String title, String body)> feastRulings() => [
  (
    'heart',
    L10n.tr('البرّ والعدل مطلوبين', 'Kindness and fairness are asked of us'),
    L10n.tr(
      'مع كل جار أو زميل مسالم من غير المسلمين، في العيد وفي غيره.',
      'With every peaceful non-Muslim neighbour or colleague, on the feast and on any other day.',
    ),
  ),
  (
    'moon',
    L10n.tr(
      'شعائر العيد الدينية ليهم هم',
      'The religious rites of the feast are theirs',
    ),
    L10n.tr(
      'المسلم مايشاركش في طقوس العيد الدينية. قال النبي ﷺ: «إن لكل قوم عيدًا، وهذا عيدنا» (متفق عليه).',
      'A Muslim does not take part in them. The Prophet ﷺ said: “Every people has a festival, and this is our festival” (al-Bukhari and Muslim).',
    ),
  ),
  (
    'info',
    L10n.tr('التهنئة فيها خلاف', 'Scholars differ on the greeting'),
    L10n.tr(
      'أجازتها دار الإفتاء المصرية من غير طقوس دينية أو ما يخالف الإسلام، وأجازها المجلس الأوروبي للإفتاء لمن بينك وبينه صلة. ومنعها ابن القيم وابن عثيمين. اسأل اللي تثق في علمه.',
      'Egypt’s Dar al-Ifta allows it without religious rites or anything against Islam, and the European Council for Fatwa allows it for people you have ties with. Ibn al-Qayyim and Ibn Uthaymin forbid it. Ask a scholar you trust.',
    ),
  ),
];

/// Where each opinion can be read in full.
List<(String, String)> feastSources() => [
  (
    L10n.tr('دار الإفتاء المصرية', 'Dar al-Ifta, Egypt'),
    'https://www.dar-alifta.org/ar/fatwa/details/13237',
  ),
  (
    L10n.tr('المجلس الأوروبي للإفتاء', 'European Council for Fatwa'),
    'https://islamonline.net/archive/%D8%AA%D9%87%D9%86%D8%A6%D8%A9-%D8%A7%D9%84%D9%86%D8%B5%D8%A7%D8%B1%D9%89-%D8%A8%D8%A3%D8%B9%D9%8A%D8%A7%D8%AF%D9%87%D9%85-%D8%AD%D9%83%D9%85%D9%87%D8%A7-%D9%88%D8%B6%D9%88%D8%A7%D8%A8%D8%B7%D9%87/',
  ),
  (
    L10n.tr('ابن القيم وابن عثيمين', 'Ibn al-Qayyim and Ibn Uthaymin'),
    'https://islamqa.info/ar/answers/947',
  ),
];
