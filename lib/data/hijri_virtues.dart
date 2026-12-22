import 'package:hijri/hijri_calendar.dart';

import 'l10n.dart';
import 'quran.dart' show sepAr, uiDigits;

/// A single verified virtue & its verbatim Qur'anic / Hadith proof for a blessed Hijri month.
class MonthEvidence {
  const MonthEvidence({
    required this.virtueAr,
    required this.virtueEn,
    required this.proofAr,
    required this.proofEn,
    required this.sourceAr,
    required this.sourceEn,
  });

  final String virtueAr;
  final String virtueEn;
  final String proofAr;
  final String proofEn;
  final String sourceAr;
  final String sourceEn;

  String get virtue => L10n.tr(virtueAr, virtueEn);
  String get proof => L10n.tr(proofAr, proofEn);
  String get source => L10n.tr(sourceAr, sourceEn);
}

/// Established, authentic virtue metadata for blessed Hijri months (Qur'an & Sahih Sunnah only).
class HijriMonthVirtue {
  const HijriMonthVirtue({
    required this.month,
    required this.nameAr,
    required this.nameEn,
    required this.badgeAr,
    required this.badgeEn,
    required this.entries,
  });

  final int month;
  final String nameAr;
  final String nameEn;
  final String badgeAr;
  final String badgeEn;
  final List<MonthEvidence> entries;

  String get name => L10n.tr(nameAr, nameEn);
  String get badge => L10n.tr(badgeAr, badgeEn);
  String get virtueAr => entries.first.virtueAr;
  String get virtueEn => entries.first.virtueEn;
  String get proofAr => entries.first.proofAr;
  String get proofEn => entries.first.proofEn;
  String get sourceAr => entries.first.sourceAr;
  String get sourceEn => entries.first.sourceEn;
  String get virtue => entries.first.virtue;
  String get proof => entries.first.proof;
  String get source => entries.first.source;

  MonthEvidence entryFor(DateTime date, {int shift = 0}) {
    final idx =
        ((date.day + shift) % entries.length + entries.length) % entries.length;
    return entries[idx];
  }
}

/// Resolved Hijri highlight for a given date: either the current month itself
/// has an established virtue, or the nearest upcoming blessed month is previewed.
class HijriMonthHighlight {
  const HijriMonthHighlight({
    required this.info,
    required this.entry,
    required this.entryIndex,
    required this.isCurrent,
    this.daysUntil = 0,
    this.nextBlessed,
  });

  final HijriMonthVirtue info;
  final MonthEvidence entry;
  final int entryIndex;
  final bool isCurrent;
  final int daysUntil;
  final HijriMonthVirtue? nextBlessed;
}

const blessedHijriMonths = <int, HijriMonthVirtue>{
  1: HijriMonthVirtue(
    month: 1,
    nameAr: 'المحرّم',
    nameEn: 'Muharram',
    badgeAr: 'شهر الله الحرام',
    badgeEn: 'Allah’s Sacred Month',
    entries: [
      MonthEvidence(
        virtueAr: 'أفضل الصيام بعد رمضان صيام شهر الله المحرم.',
        virtueEn: 'The most virtuous fast after Ramadan is Allah’s month, al-Muharram.',
        proofAr: '«أَفْضَلُ الصِّيَامِ بَعْدَ رَمَضَانَ شَهْرُ اللَّهِ الْمُحَرَّمُ»',
        proofEn: '“The best fasting after Ramadan is the month of Allah, al-Muharram.”',
        sourceAr: 'صحيح مسلم (١١٦٣)',
        sourceEn: 'Sahih Muslim (1163)',
      ),
      MonthEvidence(
        virtueAr: 'صيام يوم عاشوراء فيه يكفّر ذنوب السنة الماضية.',
        virtueEn:
            'Fasting the Day of Ashura expiates the sins of the previous year.',
        proofAr: '«صِيَامُ يَوْمِ عَاشُورَاءَ أَحْتَسِبُ عَلَى اللَّهِ أَنْ يُكَفِّرَ السَّنَةَ الَّتِي قَبْلَهُ»',
        proofEn: '“Fasting the day of Ashura, I hope from Allah it will expiate the year before it.”',
        sourceAr: 'صحيح مسلم (١١٦٢)',
        sourceEn: 'Sahih Muslim (1162)',
      ),
      MonthEvidence(
        virtueAr: 'أحد الأشهر الحرم الأربعة التي عظّم الله حرمتها.',
        virtueEn: 'One of the four Sacred Months honored by Allah.',
        proofAr: '﴿إِنَّ عِدَّةَ الشُّهُورِ عِندَ اللَّهِ اثْنَا عَشَرَ شَهْرًا ... مِنْهَا أَرْبَعَةٌ حُرُمٌ فَلَا تَظْلِمُوا فِيهِنَّ أَنفُسَكُمْ﴾',
        proofEn: '“Indeed, the number of months with Allah is twelve... of which four are sacred, so do not wrong yourselves during them.”',
        sourceAr: 'التوبة: ٣٦، البخاري (٣١٩٧)',
        sourceEn: 'At-Tawbah 36 · Bukhari (3197)',
      ),
    ],
  ),
  7: HijriMonthVirtue(
    month: 7,
    nameAr: 'رجب',
    nameEn: 'Rajab',
    badgeAr: 'من الأشهر الحُرُم',
    badgeEn: 'Sacred Month',
    entries: [
      MonthEvidence(
        virtueAr: 'شهر حرام فرد نهى الله فيه عن الظلم وعظّم شأنه.',
        virtueEn: 'A solitary Sacred Month in which Allah forbade injustice and magnified sanctity.',
        proofAr: '«السَّنَةُ اثْنَا عَشَرَ شَهْرًا، مِنْهَا أَرْبَعَةٌ حُرُمٌ: ثَلَاثٌ مُتَوَالِيَاتٌ: ذُو الْقَعْدَةِ وَذُو الْحِجَّةِ وَالْمُحَرَّمُ، وَرَجَبُ مُضَرَ»',
        proofEn: '“The year is twelve months, of which four are sacred: three consecutive — Dhul-Qi’dah, Dhul-Hijjah, Muharram — and Rajab of Mudar.”',
        sourceAr: 'البخاري (٣١٩٧) ومسلم (١٦٧٩)',
        sourceEn: 'Bukhari (3197) & Muslim (1679)',
      ),
      MonthEvidence(
        virtueAr: 'تعظيم حرمات الله وشعائره في الأشهر الحرم علامة تقوى القلوب.',
        virtueEn: 'Revering Allah’s sacred bounds during the Sacred Months is a sign of piety.',
        proofAr: '﴿ذَٰلِكَ وَمَن يُعَظِّمْ حُرُمَاتِ اللَّهِ فَهُوَ خَيْرٌ لَّهُ عِندَ رَبِّهِ﴾',
        proofEn: '“Whoever honors the sacred ordinances of Allah — it is best for him in the sight of his Lord.”',
        sourceAr: 'الحج: ٣٠، التوبة: ٣٦',
        sourceEn: 'Al-Hajj 30 · At-Tawbah 36',
      ),
    ],
  ),
  8: HijriMonthVirtue(
    month: 8,
    nameAr: 'شعبان',
    nameEn: 'Sha’ban',
    badgeAr: 'تُرفع فيه الأعمال',
    badgeEn: 'Deeds Raised',
    entries: [
      MonthEvidence(
        virtueAr:
            'شهر يغفل الناس عنه بين رجب ورمضان، تُرفع فيه الأعمال إلى الله.',
        virtueEn: 'A month people overlook between Rajab and Ramadan, when deeds are raised to Allah.',
        proofAr: '«ذَلِكَ شَهْرٌ يَغْفُلُ النَّاسُ عَنْهُ بَيْنَ رَجَبٍ وَرَمَضَانَ، وَهُوَ شَهْرٌ تُرْفَعُ فِيهِ الْأَعْمَالُ إِلَى رَبِّ الْعَالَمِينَ، فَأُحِبُّ أَنْ يُرْفَعَ عَمَلِي وَأَنَا صَائِمٌ»',
        proofEn: '“That is a month people neglect between Rajab and Ramadan; deeds are raised in it to the Lord of the worlds, so I love for my deeds to be raised while fasting.”',
        sourceAr: 'سنن النسائي (٢٣٥٧، حسّن إسناده الألباني)',
        sourceEn: 'An-Nasa’i (2357 · Hasan)',
      ),
      MonthEvidence(
        virtueAr: 'كان النبي ﷺ يكثر من الصيام فيه توطئةً واستعداداً لرمضان.',
        virtueEn: 'The Prophet ﷺ fasted in Sha’ban more than any month besides Ramadan.',
        proofAr: '«مَا رَأَيْتُ رَسُولَ اللَّهِ ﷺ اسْتَكْمَلَ صِيَامَ شَهْرٍ قَطُّ إِلَّا رَمَضَانَ، وَمَا رَأَيْتُهُ فِي شَهْرٍ أَكْثَرَ مِنْهُ صِيَامًا فِي شَعْبَانَ»',
        proofEn: '“I never saw the Messenger of Allah ﷺ fast an entire month except Ramadan, nor fast more in any month than Sha’ban.”',
        sourceAr: 'البخاري (١٩٦٩) ومسلم (١١٥٦)',
        sourceEn: 'Bukhari (1969) & Muslim (1156)',
      ),
    ],
  ),
  9: HijriMonthVirtue(
    month: 9,
    nameAr: 'رمضان',
    nameEn: 'Ramadan',
    badgeAr: 'شهر القرآن',
    badgeEn: 'Month of the Qur’an',
    entries: [
      MonthEvidence(
        virtueAr: 'شهر نزول القرآن الكريم هدىً للناس وبصيرةً في الدين.',
        virtueEn: 'The month in which the Noble Qur’an was sent down as guidance for mankind.',
        proofAr: '﴿شَهْرُ رَمَضَانَ الَّذِي أُنزِلَ فِيهِ الْقُرْآنُ هُدًى لِّلنَّاسِ وَبَيِّنَاتٍ مِّنَ الْهُدَىٰ وَالْفُرْقَانِ﴾',
        proofEn: '“The month of Ramadan in which the Qur’an was revealed, a guidance for the people and clear proofs.”',
        sourceAr: 'سورة البقرة: ١٨٥',
        sourceEn: 'Surah Al-Baqarah 185',
      ),
      MonthEvidence(
        virtueAr:
            'صيامه وقيامه إيماناً واحتساباً يغفر الله به ما تقدم من الذنب.',
        virtueEn: 'Fasting and standing in prayer during Ramadan with faith bring forgiveness of past sins.',
        proofAr: '«مَنْ صَامَ رَمَضَانَ إِيمَانًا وَاحْتِسَابًا غُفِرَ لَهُ مَا تَقَدَّمَ مِنْ ذَنْبِهِ»',
        proofEn: '“Whoever fasts Ramadan out of faith and seeking reward will have his past sins forgiven.”',
        sourceAr: 'البخاري (٣٨) ومسلم (٧٦٠)',
        sourceEn: 'Bukhari (38) & Muslim (760)',
      ),
      MonthEvidence(
        virtueAr: 'في عشره الأواخر ليلة القدر، العمل فيها خير من ألف شهر.',
        virtueEn: 'Its final ten nights hold Laylat al-Qadr, better than a thousand months of worship.',
        proofAr: '﴿لَيْلَةُ الْقَدْرِ خَيْرٌ مِّنْ أَلْفِ شَهْرٍ﴾ · «تَحَرَّوْا لَيْلَةَ الْقَدْرِ فِي الْعَشْرِ الْأَوَاخِرِ»',
        proofEn: '“The Night of Decree is better than a thousand months.” · “Seek it in the last ten nights.”',
        sourceAr: 'القدر: ٣، البخاري (٢٠١٧) ومسلم (١١٦٩)',
        sourceEn: 'Al-Qadr 3 · Bukhari (2017)',
      ),
    ],
  ),
  10: HijriMonthVirtue(
    month: 10,
    nameAr: 'شوّال',
    nameEn: 'Shawwal',
    badgeAr: 'ستّ من شوّال',
    badgeEn: 'Six of Shawwal',
    entries: [
      MonthEvidence(
        virtueAr: 'من صام رمضان وأتبعه ستّاً من شوّال نال أجر صيام الدهر كله.',
        virtueEn: 'Fasting six days of Shawwal after Ramadan carries the reward of fasting a lifetime.',
        proofAr: '«مَنْ صَامَ رَمَضَانَ ثُمَّ أَتْبَعَهُ سِتًّا مِنْ شَوَّالٍ كَانَ كَصِيَامِ الدَّهْرِ»',
        proofEn: '“Whoever fasts Ramadan and follows it with six days of Shawwal, it is as if he fasted the entire year.”',
        sourceAr: 'صحيح مسلم (١١٦٤)',
        sourceEn: 'Sahih Muslim (1164)',
      ),
      MonthEvidence(
        virtueAr: 'أول أشهر الحج المعلومات وموسم استدامة الطاعة بعد رمضان.',
        virtueEn: 'First of the appointed months of Hajj and continuity of worship after Ramadan.',
        proofAr: '﴿الْحَجُّ أَشْهُرٌ مَّعْلُومَاتٌ﴾',
        proofEn: '“Hajj is during well-known months.”',
        sourceAr: 'البقرة: ١٩٧، تعليق البخاري',
        sourceEn: 'Al-Baqarah 197 · Al-Bukhari',
      ),
    ],
  ),
  11: HijriMonthVirtue(
    month: 11,
    nameAr: 'ذو القعدة',
    nameEn: 'Dhul-Qi’dah',
    badgeAr: 'من الأشهر الحُرُم',
    badgeEn: 'Sacred Month',
    entries: [
      MonthEvidence(
        virtueAr: 'مطلع الأشهر الحرم المتوالية وأحد أشهر الحج المعلومات.',
        virtueEn: 'Opening of the three consecutive Sacred Months and one of the months of Hajj.',
        proofAr: '«مِنْهَا أَرْبَعَةٌ حُرُمٌ: ذُو الْقَعْدَةِ وَذُو الْحِجَّةِ وَالْمُحَرَّمُ، وَرَجَبُ مُضَرَ»',
        proofEn: '“Of them four are sacred: Dhul-Qi’dah, Dhul-Hijjah, al-Muharram, and Rajab of Mudar.”',
        sourceAr: 'البخاري (٣١٩٧) ومسلم (١٦٧٩)',
        sourceEn: 'Bukhari (3197) & Muslim (1679)',
      ),
      MonthEvidence(
        virtueAr: 'كل عُمَر النبي ﷺ الأربع كانت في ذي القعدة.',
        virtueEn: 'Every single ‘Umrah performed by the Prophet ﷺ took place in Dhul-Qi’dah.',
        proofAr: '«اعْتَمَرَ رَسُولُ اللَّهِ ﷺ أَرْبَعَ عُمَرٍ كُلَّهُنَّ فِي ذِي الْقَعْدَةِ، إِلَّا الَّتِي مَعَ حَجَّتِهِ»',
        proofEn: '“The Messenger of Allah ﷺ performed four ‘Umrahs, all of them in Dhul-Qi’dah except the one with his Hajj.”',
        sourceAr: 'البخاري (٤١٤٨) ومسلم (١٢٥٣)',
        sourceEn: 'Bukhari (4148) & Muslim (1253)',
      ),
    ],
  ),
  12: HijriMonthVirtue(
    month: 12,
    nameAr: 'ذو الحجة',
    nameEn: 'Dhul-Hijjah',
    badgeAr: 'عشر ذي الحجة',
    badgeEn: 'Ten Days of Dhul-Hijjah',
    entries: [
      MonthEvidence(
        virtueAr:
            'عشره الأوائل أفضل أيام الدنيا وأحبّها إلى الله للعمل الصالح.',
        virtueEn: 'Its first ten days are the best days of the world for righteous deeds.',
        proofAr: '«مَا مِنْ أَيَّامٍ الْعَمَلُ الصَّالِحُ فِيهِنَّ أَحَبُّ إِلَى اللَّهِ مِنْ هَذِهِ الْأَيَّامِ الْعَشْرِ»',
        proofEn: '“There are no days in which righteous deeds are dearer to Allah than these ten days.”',
        sourceAr: 'البخاري (٩٦٩) وأبو داود (٢٤٣٨)',
        sourceEn: 'Bukhari (969) & Abu Dawud (2438)',
      ),
      MonthEvidence(
        virtueAr: 'صيام يوم عرفة يكفّر سنتين، ودعاؤه خير الدعاء.',
        virtueEn: 'Fasting the Day of ‘Arafah expiates two years, and its supplication is the finest.',
        proofAr: '«صِيَامُ يَوْمِ عَرَفَةَ أَحْتَسِبُ عَلَى اللَّهِ أَنْ يُكَفِّرَ السَّنَةَ الَّتِي قَبْلَهُ وَالسَّنَةَ الَّتِي بَعْدَهُ»',
        proofEn: '“Fasting the day of ‘Arafah, I hope from Allah it will expiate the year before it and the year after it.”',
        sourceAr: 'صحيح مسلم (١١٦٢)',
        sourceEn: 'Sahih Muslim (1162)',
      ),
      MonthEvidence(
        virtueAr: 'أيام النحر والتشريق أيام ذكر وتكبير وشكر لله تعالى.',
        virtueEn: 'Days of Sacrifice and Tashriq are days of remembrance, Takbir, and gratitude.',
        proofAr: '﴿وَيَذْكُرُوا اسْمَ اللَّهِ فِي أَيَّامٍ مَّعْلُومَاتٍ﴾ · «أَيَّامُ التَّشْرِيقِ أَيَّامُ أَكْلٍ وَشُرْبٍ وَذِكْرٍ لِلَّهِ»',
        proofEn: '“Mention the name of Allah on known days.” · “The days of Tashriq are days of remembrance of Allah.”',
        sourceAr: 'الحج: ٢٨، صحيح مسلم (١١٤١)',
        sourceEn: 'Al-Hajj 28 · Sahih Muslim (1141)',
      ),
    ],
  ),
};

HijriCalendar _hijriFor(DateTime date, int adjust) =>
    HijriCalendar.fromDate(date.add(Duration(days: adjust)));

/// Returns the current blessed Hijri month if active, otherwise the nearest
/// upcoming blessed Hijri month with the number of days remaining until day 1.
HijriMonthHighlight? hijriMonthHighlight(
  DateTime date, {
  int adjust = 0,
  int shift = 0,
}) {
  final today = _hijriFor(date, adjust);
  final cur = blessedHijriMonths[today.hMonth];
  if (cur != null) {
    HijriMonthVirtue? next;
    if (today.hDay >= 25) {
      next = blessedHijriMonths[(today.hMonth % 12) + 1];
    }
    final idx =
        ((date.day + shift) % cur.entries.length + cur.entries.length) %
        cur.entries.length;
    return HijriMonthHighlight(
      info: cur,
      entry: cur.entries[idx],
      entryIndex: idx,
      isCurrent: true,
      nextBlessed: next,
    );
  }
  for (var offset = 1; offset <= 190; offset++) {
    final probe = _hijriFor(date.add(Duration(days: offset)), adjust);
    final hit = blessedHijriMonths[probe.hMonth];
    if (hit != null && probe.hDay == 1) {
      final idx =
          ((date.day + shift) % hit.entries.length + hit.entries.length) %
          hit.entries.length;
      return HijriMonthHighlight(
        info: hit,
        entry: hit.entries[idx],
        entryIndex: idx,
        isCurrent: false,
        daysUntil: offset,
      );
    }
  }
  return null;
}

/// Returns context-aware virtues for the current day of week, sacred Hijri days,
/// and time of day (e.g. Friday, Mon/Thu, White Days, Duha, last third of the night).
List<({String tagAr, String tagEn, MonthEvidence entry})> dayAndTimeVirtues(
  DateTime now, {
  int adjust = 0,
}) {
  final h = _hijriFor(now, adjust);
  final out = <({String tagAr, String tagEn, MonthEvidence entry})>[];

  // 1. Sacred days of week & Hijri calendar
  if (now.weekday == DateTime.friday) {
    out.add((
      tagAr: 'فضل يوم الجمعة',
      tagEn: 'Blessed Friday',
      entry: MonthEvidence(
        virtueAr:
            'خير يوم طلعت عليه الشمس؛ فيه ساعة إجابة لا يُرد فيها الدعاء.',
        virtueEn: 'The best day the sun rises upon, holding an hour when supplication is answered.',
        proofAr: '«خَيْرُ يَوْمٍ طَلَعَتْ عَلَيْهِ الشَّمْسُ يَوْمُ الْجُمُعَةِ... فِيهِ سَاعَةٌ لَا يُوَافِقُهَا عَبْدٌ مُسْلِمٌ يَسْأَلُ اللَّهَ فِيهَا خَيْرًا إِلَّا أَعْطَاهُ إِيَّاهُ»',
        proofEn: '“The best day on which the sun has risen is Friday... in it is an hour no Muslim asks Allah for good except He grants it.”',
        sourceAr: 'صحيح البخاري (٩٣٥) ومسلم (٨٥٤)',
        sourceEn: 'Bukhari (935) & Muslim (854)',
      ),
    ));
    out.add((
      tagAr: 'الصلاة على النبي ﷺ',
      tagEn: 'Salawat on Friday',
      entry: MonthEvidence(
        virtueAr: 'الإكثار من الصلاة على النبي ﷺ يوم الجمعة من أحب القربات.',
        virtueEn: 'Multiplying prayers upon the Prophet ﷺ on Friday is specially commended.',
        proofAr: '«أَكْثِرُوا الصَّلَاةَ عَلَيَّ فِيهِ، فَإِنَّ صَلَاتَكُمْ مَعْرُوضَةٌ عَلَيَّ»',
        proofEn: '“Invoke blessings upon me abundantly on Friday, for your blessings are presented to me.”',
        sourceAr: 'أبو داود (١٠٤٧)، الأعظمي: صحيح',
        sourceEn: 'Abu Dawud (1047), al-A‘zami: Sahih',
      ),
    ));
  } else if (now.weekday == DateTime.monday ||
      now.weekday == DateTime.thursday) {
    final dayAr = now.weekday == DateTime.monday ? 'الإثنين' : 'الخميس';
    final dayEn = now.weekday == DateTime.monday ? 'Monday' : 'Thursday';
    out.add((
      tagAr: 'فضل يوم $dayAr',
      tagEn: 'Blessed $dayEn',
      entry: MonthEvidence(
        virtueAr:
            'تُعرض فيه الأعمال على الله وتُفتح أبواب الجنة؛ ويُستحب صيامه.',
        virtueEn: 'Deeds are presented to Allah and Paradise’s gates are opened; fasting it is Sunnah.',
        proofAr: '«تُعْرَضُ الْأَعْمَالُ يَوْمَ الاِثْنَيْنِ وَالْخَمِيسِ، فَأُحِبُّ أَنْ يُعْرَضَ عَمَلِي وَأَنَا صَائِمٌ»',
        proofEn: '“Deeds are presented on Monday and Thursday, so I love for my deeds to be raised while fasting.”',
        sourceAr: 'الترمذي (٧٤٧) وصحيح مسلم (٢٥٦٥)',
        sourceEn: 'Tirmidhi (747) & Muslim (2565)',
      ),
    ));
  }

  if (h.hDay >= 13 &&
      h.hDay <= 15 &&
      h.hMonth != 9 &&
      !(h.hMonth == 12 && h.hDay == 13)) {
    out.add((
      tagAr: 'الأيام البيض (${uiDigits(h.hDay)})',
      tagEn: 'White Days (${h.hDay})',
      entry: MonthEvidence(
        virtueAr: 'صيام الأيام البيض ١٣ و١٤ و١٥ يعدل أجر صيام الشهر كله.',
        virtueEn: 'Fasting the White Days (13th, 14th, 15th) equals the reward of fasting all month.',
        proofAr:
            '«صِيَامُ ثَلَاثَةِ أَيَّامٍ مِنْ كُلِّ شَهْرٍ صِيَامُ الدَّهْرِ»',
        proofEn: '“Fasting three days of every month is equivalent to fasting perpetually.”',
        sourceAr: 'البخاري (١٩٧٩) ومسلم (١١٥٩)',
        sourceEn: 'Bukhari (1979) & Muslim (1159)',
      ),
    ));
  }

  // 2. Time-of-day live sacred moments
  final hr = now.hour;
  if (hr >= 1 && hr < 5) {
    out.add((
      tagAr: 'وقت السَّحر والقيام',
      tagEn: 'Pre-dawn & Tahajjud',
      entry: MonthEvidence(
        virtueAr: 'ساعة الإجابة والاستغفار في الثلث الأخير من الليل.',
        virtueEn: 'The last third of the night when supplications are answered and forgiveness granted.',
        proofAr: '«يَنْزِلُ رَبُّنَا كُلَّ لَيْلَةٍ إِلَى السَّمَاءِ الدُّنْيَا حِينَ يَبْقَى ثُلُثُ اللَّيْلِ الْآخِرُ يَقُولُ: مَنْ يَدْعُونِي فَأَسْتَجِيبَ لَهُ»',
        proofEn: '“Our Lord descends in the last third of the night saying: Who will supplicate to Me so I may answer him?”',
        sourceAr: 'البخاري (١١٤٥) ومسلم (٧٥٨)',
        sourceEn: 'Bukhari (1145) & Muslim (758)',
      ),
    ));
  } else if (hr >= 6 && hr < 11) {
    out.add((
      tagAr: 'وقت الضحى والأوابين',
      tagEn: 'Duha · Morning Prayer',
      entry: MonthEvidence(
        virtueAr: 'ركعتا الضحى تجزئ عن صدقة كل مفصل في جسدك هذا الصباح.',
        virtueEn: 'Two rak‘ahs of Duha suffice as charity for every joint in your body this morning.',
        proofAr: '«يُصْبِحُ عَلَى كُلِّ سُلَامَى مِنْ أَحَدِكُمْ صَدَقَةٌ... وَيُجْزِئُ مِنْ ذَلِكَ رَكْعَتَانِ يَرْكَعُهُمَا مِنَ الضُّحَى»',
        proofEn: '“Charity is due for every joint upon waking... and two rak‘ahs of Duha suffice for all of that.”',
        sourceAr: 'صحيح مسلم (٧٢٠)',
        sourceEn: 'Sahih Muslim (720)',
      ),
    ));
  } else if (hr >= 15 && hr < 18) {
    out.add((
      tagAr: 'عشية اليوم قبل الغروب',
      tagEn: 'Evening Remembrance',
      entry: MonthEvidence(
        virtueAr: 'التسبيح والحمد والاستغفار قبل غروب الشمس زينة العشيّ.',
        virtueEn: 'Glorifying Allah and seeking forgiveness before sunset illuminates the evening.',
        proofAr: '﴿وَسَبِّحْ بِحَمْدِ رَبِّكَ قَبْلَ طُلُوعِ الشَّمْسِ وَقَبْلَ غُرُوبِهَا﴾',
        proofEn: '“And exalt Allah with praise before the rising of the sun and before its setting.”',
        sourceAr: 'سورة طه: ١٣٠',
        sourceEn: 'Surah Ta-Ha 130',
      ),
    ));
  }

  // Always offer Qur'an & Dhikr reminder as part of today's cycling pool
  out.add((
    tagAr: 'تلاوة القرآن والذكر',
    tagEn: 'Qur’an & Remembrance',
    entry: MonthEvidence(
      virtueAr: 'اجعل للقرآن والذكر نصيباً ثابتاً في يومك ولا تهجره.',
      virtueEn: 'Keep a steady daily portion of the Qur’an and Dhikr so your heart stays alive.',
      proofAr: '«اقْرَءُوا الْقُرْآنَ فَإِنَّهُ يَأْتِي يَوْمَ الْقِيَامَةِ شَفِيعًا لِأَصْحَابِهِ»',
      proofEn: '“Recite the Qur’an, for on the Day of Resurrection it will come as an intercessor for its companions.”',
      sourceAr: 'صحيح مسلم (٨٠٤)',
      sourceEn: 'Sahih Muslim (804)',
    ),
  ));

  return out;
}

/// Formats remaining days until the next blessed Hijri month in Arabic or English.
String hijriDaysUntilLabel(int days) {
  if (days <= 0) return L10n.tr('اليوم', 'Today');
  if (days == 1) return L10n.tr('غداً', 'Tomorrow');
  if (L10n.isEn) return L10n.t('in $days days');
  return sepAr('بعد ${uiDigits(days)} ${days <= 10 ? 'أيام' : 'يوماً'}');
}
