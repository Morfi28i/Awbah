import 'l10n.dart';
import 'quran.dart' show uiDigits;

/// T-42: the separate «الصلاة على النبي ﷺ» reminder — authentic wordings and
/// virtues only (Qur'an + Sahih / Hasan hadith, with the source on every card).
class SalawatText {
  const SalawatText(this.ar, this.en, this.source);
  final String ar;
  final String en;
  final String source;
}

const salawatForms = [
  SalawatText(
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'O Allah, send blessings and peace upon our Prophet Muhammad',
    '',
  ),
  SalawatText(
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ',
    'O Allah, send blessings upon Muhammad and the family of Muhammad, as You sent blessings upon Ibrahim and the family of Ibrahim; You are Praiseworthy, Glorious',
    'صحيح البخاري (٣٣٧٠)',
  ),
  SalawatText(
    'اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ',
    'O Allah, bless Muhammad and the family of Muhammad, as You blessed Ibrahim and the family of Ibrahim; You are Praiseworthy, Glorious',
    'صحيح البخاري (٣٣٧٠)',
  ),
  SalawatText(
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَأَزْوَاجِهِ وَذُرِّيَّتِهِ، كَمَا صَلَّيْتَ عَلَى آلِ إِبْرَاهِيمَ',
    'O Allah, send blessings upon Muhammad, his wives and his offspring, as You sent blessings upon the family of Ibrahim',
    'صحيح البخاري (٣٣٦٩) ومسلم (٤٠٧)',
  ),
  SalawatText(
    'صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ',
    'May Allah send blessings and peace upon him',
    '',
  ),
];

/// Why — shown under the wording in the expanded notification.
const salawatVirtues = [
  SalawatText(
    '﴿إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ۚ يَا أَيُّهَا الَّذِينَ آمَنُوا صَلُّوا عَلَيْهِ وَسَلِّمُوا تَسْلِيمًا﴾',
    'Allah and His angels send blessings upon the Prophet. O you who believe, send blessings upon him and greet him with peace.',
    'الأحزاب ٥٦',
  ),
  SalawatText(
    '«مَنْ صَلَّى عَلَيَّ وَاحِدَةً صَلَّى اللَّهُ عَلَيْهِ عَشْرًا»',
    'Whoever sends one blessing upon me, Allah sends ten upon him.',
    'صحيح مسلم (٤٠٨)',
  ),
  SalawatText(
    '«إِنَّ أَوْلَى النَّاسِ بِي يَوْمَ الْقِيَامَةِ أَكْثَرُهُمْ عَلَيَّ صَلَاةً»',
    'The closest of people to me on the Day of Resurrection are those who sent the most blessings upon me.',
    'سنن الترمذي (٤٨٤) · حسن',
  ),
  SalawatText(
    '«الْبَخِيلُ الَّذِي مَنْ ذُكِرْتُ عِنْدَهُ فَلَمْ يُصَلِّ عَلَيَّ»',
    'The miser is the one in whose presence I am mentioned and he does not send blessings upon me.',
    'سنن الترمذي (٣٥٤٦) · صحيح',
  ),
  SalawatText(
    '«أَكْثِرُوا عَلَيَّ مِنَ الصَّلَاةِ يَوْمَ الْجُمُعَةِ… فَإِنَّ صَلَاتَكُمْ مَعْرُوضَةٌ عَلَيَّ»',
    'Send many blessings upon me on Friday… for your blessings are presented to me.',
    'سنن أبي داود (١٠٤٧) · صحيح',
  ),
];

/// The reminder's window choices (hours of the day), shared by Settings and
/// the Customize hub so both always offer the same options.
const salawatStartHours = [6, 8, 10, 12];
const salawatEndHours = [18, 20, 22, 24];

String salawatHourLabel(int h) {
  final h12 = h % 12 == 0 ? 12 : h % 12;
  final pm = h >= 12 && h < 24;
  return L10n.isEn
      ? '$h12 ${pm ? 'PM' : 'AM'}'
      : '${uiDigits(h12)} ${pm ? 'م' : 'ص'}';
}
