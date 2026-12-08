/// T-29: short, authentic adhkar (Qur'an or sahih/hasan hadith), each with its
/// source in the data. Used by the Today mihrab line, «نسمة ذكر» (the side
/// capsule, with Surah/Ayah or concise virtue underneath) and the «أذكار قصيرة جامعة» chapter.
class ShortDhikr {
  const ShortDhikr(
    this.ar,
    this.en,
    this.src,
    this.srcEn, [
    this.count = 1,
    this.virtue,
  ]);
  final String ar;
  final String en;
  final String src;
  final String srcEn;
  final int count;
  final String? virtue;

  /// Subtitle shown underneath the side-capsule text:
  /// - Qur'anic ayahs (`src` contains `:`) → `سورة <اسم السورة> · آية <الرقم>`
  /// - Prophetic adhkar → brief authentic [virtue] (or source fallback).
  String get sideMeta {
    final colon = src.indexOf(':');
    if (colon > 0) {
      final surah = src.substring(0, colon).trim();
      final ayah = src.substring(colon + 1).trim();
      final kind =
          ayah.contains('–') || ayah.contains('-') ? 'الآيتان' : 'آية';
      return 'سورة $surah · $kind $ayah';
    }
    return (virtue != null && virtue!.trim().isNotEmpty) ? virtue! : src;
  }
}

const shortAdhkar = <ShortDhikr>[
  ShortDhikr(
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'Glory and praise be to Allah',
    'متفق عليه',
    'Bukhari & Muslim',
    100,
    'من قالها مائة مرة حُطَّت خطاياه وإن كانت مثل زبد البحر',
  ),
  ShortDhikr(
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'Glory and praise be to Allah, glory be to Allah the Almighty',
    'متفق عليه',
    'Bukhari & Muslim',
    1,
    'كلمتان خفيفتان على اللسان ثقيلتان في الميزان حبيبتان إلى الرحمن',
  ),
  ShortDhikr(
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'There is no might nor power except with Allah',
    'متفق عليه',
    'Bukhari & Muslim',
    1,
    'كنز من كنوز الجنة',
  ),
  ShortDhikr(
    'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
    'Glory be to Allah, praise be to Allah, none is worthy of worship but Allah, Allah is the Greatest',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'أحبّ الكلام إلى الله وأثقل في الميزان',
  ),
  ShortDhikr(
    'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
    'I seek Allah’s forgiveness and turn to Him in repentance',
    'صحيح البخاري',
    'Sahih al-Bukhari',
    1,
    'كان النبي ﷺ يستغفر ويتوب في اليوم أكثر من سبعين مرة',
  ),
  ShortDhikr(
    'لَا إِلَهَ إِلَّا اللَّهُ',
    'None is worthy of worship but Allah',
    'رواه الترمذي',
    'Jami at-Tirmidhi',
    1,
    'أفضل الذكر لا إله إلا الله',
  ),
  ShortDhikr(
    'الْحَمْدُ لِلَّهِ',
    'All praise is for Allah',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'الحمد لله تملأ الميزان',
  ),
  ShortDhikr(
    'سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ',
    'Glory be to Allah, and praise be to Allah',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'تملآن ما بين السماوات والأرض',
  ),
  ShortDhikr(
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'O Allah, send blessings and peace upon our Prophet Muhammad',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'من صلّى عليّ واحدة صلّى الله عليه عشراً',
  ),
  ShortDhikr(
    'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
    'Allah is sufficient for us, and He is the best Disposer of affairs',
    'آل عمران: ١٧٣',
    'Al ‘Imran · 173',
  ),
  ShortDhikr(
    'لَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
    'None is worthy of worship but You, glory be to You; I have been of the wrongdoers',
    'الأنبياء: ٨٧',
    'Al-Anbiya · 87',
  ),
  ShortDhikr(
    'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ',
    'My Lord, forgive me and accept my repentance; You are the Accepting of repentance, the Merciful',
    'رواه أبو داود والترمذي',
    'Abu Dawud & at-Tirmidhi',
    1,
    'دعاء الاستغفار والتوبة كان النبي ﷺ يردّده في المجلس',
  ),
  ShortDhikr(
    'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    'Our Lord, give us good in this world and good in the Hereafter, and protect us from the Fire',
    'البقرة: ٢٠١',
    'Al-Baqarah · 201',
  ),
  ShortDhikr(
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ عَدَدَ خَلْقِهِ وَرِضَا نَفْسِهِ وَزِنَةَ عَرْشِهِ وَمِدَادَ كَلِمَاتِهِ',
    'Glory and praise be to Allah, as many as His creation, as He pleases, as heavy as His Throne, as much as the ink of His words',
    'صحيح مسلم',
    'Sahih Muslim',
    3,
    'تسبيح مضاعف الأجر أضعافاً كثيرة من أذكار الصباح',
  ),
  ShortDhikr(
    'اللَّهُ أَكْبَرُ كَبِيرًا، وَالْحَمْدُ لِلَّهِ كَثِيرًا، وَسُبْحَانَ اللَّهِ بُكْرَةً وَأَصِيلًا',
    'Allah is the Greatest, much praise to Allah, and glory be to Allah morning and evening',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'كلمات عظيمة فُتحت لها أبواب السماء',
  ),
  ShortDhikr(
    'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ',
    'O Turner of hearts, keep my heart firm upon Your religion',
    'رواه الترمذي',
    'Jami at-Tirmidhi',
    1,
    'أكثر دعاء النبي ﷺ لثبات القلب على الإيمان',
  ),
  ShortDhikr(
    'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ',
    'O Allah, I seek refuge in You from worry and grief',
    'صحيح البخاري',
    'Sahih al-Bukhari',
    1,
    'دعاء تفريج الهمّ والحزن والكرب',
  ),
  ShortDhikr(
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى',
    'O Allah, I ask You for guidance, piety, chastity and self-sufficiency',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'دعاء جامع للهدى والتقى والعفاف والغنى',
  ),
  ShortDhikr(
    'رَبِّ زِدْنِي عِلْمًا',
    'My Lord, increase me in knowledge',
    'طه: ١١٤',
    'Ta-Ha · 114',
  ),
  ShortDhikr(
    'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي',
    'My Lord, expand my chest for me and ease my task for me',
    'طه: ٢٥–٢٦',
    'Ta-Ha · 25–26',
  ),
  ShortDhikr(
    'اللَّهُمَّ اغْفِرْ لِي وَارْحَمْنِي وَاهْدِنِي وَعَافِنِي وَارْزُقْنِي',
    'O Allah, forgive me, have mercy on me, guide me, keep me well and provide for me',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'كلمات تجمع خير الدنيا والآخرة',
  ),
  ShortDhikr(
    'رَبَّنَا لَا تُزِغْ قُلُوبَنَا بَعْدَ إِذْ هَدَيْتَنَا',
    'Our Lord, let not our hearts deviate after You have guided us',
    'آل عمران: ٨',
    'Al ‘Imran · 8',
  ),
  ShortDhikr(
    'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا',
    'I am pleased with Allah as Lord, Islam as religion and Muhammad ﷺ as Prophet',
    'رواه أبو داود والترمذي',
    'Abu Dawud & at-Tirmidhi',
    1,
    'من قالها رضي الله عنه يوم القيامة',
  ),
  ShortDhikr(
    'رَبِّ اجْعَلْنِي مُقِيمَ الصَّلَاةِ وَمِنْ ذُرِّيَّتِي',
    'My Lord, make me an establisher of prayer, and from my descendants',
    'إبراهيم: ٤٠',
    'Ibrahim · 40',
  ),
  ShortDhikr(
    'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
    'My Lord, have mercy on them as they raised me when I was small',
    'الإسراء: ٢٤',
    'Al-Isra · 24',
  ),
  ShortDhikr(
    'اللَّهُمَّ آتِ نَفْسِي تَقْوَاهَا، وَزَكِّهَا أَنْتَ خَيْرُ مَنْ زَكَّاهَا',
    'O Allah, grant my soul its piety and purify it; You are the best to purify it',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'دعاء صلاح النفس وتزكيتها',
  ),
  ShortDhikr(
    'سُبْحَانَ الْمَلِكِ الْقُدُّوسِ',
    'Glory be to the King, the Most Holy',
    'رواه أبو داود والنسائي',
    'Abu Dawud & an-Nasa’i',
    3,
    'تسبيح النبي ﷺ بعد الوتر ثلاثاً',
  ),
  ShortDhikr(
    'إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ',
    'Indeed we belong to Allah, and to Him we return',
    'البقرة: ١٥٦',
    'Al-Baqarah · 156',
  ),
  ShortDhikr(
    'رَبِّ إِنِّي لِمَا أَنْزَلْتَ إِلَيَّ مِنْ خَيْرٍ فَقِيرٌ',
    'My Lord, I am in need of whatever good You send down to me',
    'القصص: ٢٤',
    'Al-Qasas · 24',
  ),
  ShortDhikr(
    'اللَّهُمَّ اهْدِنِي وَسَدِّدْنِي',
    'O Allah, guide me and keep me on the right course',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'سؤال الهداية والاستقامة على الحق',
  ),
  ShortDhikr(
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْجَنَّةَ وَأَعُوذُ بِكَ مِنَ النَّارِ',
    'O Allah, I ask You for Paradise and seek refuge in You from the Fire',
    'رواه أبو داود',
    'Sunan Abi Dawud',
    1,
    'سؤال الجنة والاستعاذة من النار',
  ),
  ShortDhikr(
    'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ',
    'Our Lord, grant us from our spouses and offspring comfort to our eyes',
    'الفرقان: ٧٤',
    'Al-Furqan · 74',
  ),
  ShortDhikr(
    'وَأُفَوِّضُ أَمْرِي إِلَى اللَّهِ',
    'And I entrust my affair to Allah',
    'غافر: ٤٤',
    'Ghafir · 44',
  ),
  ShortDhikr(
    'لَا إِلَهَ إِلَّا اللَّهُ الْعَظِيمُ الْحَلِيمُ',
    'None is worthy of worship but Allah, the Almighty, the Forbearing',
    'متفق عليه',
    'Bukhari & Muslim',
    1,
    'دعاء الكرب عند الشدائد',
  ),
  ShortDhikr(
    'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ',
    'Allah is sufficient for me; none is worthy of worship but Him; in Him I trust',
    'التوبة: ١٢٩',
    'At-Tawbah · 129',
  ),
  ShortDhikr(
    'رَبَّنَا ظَلَمْنَا أَنْفُسَنَا وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ',
    'Our Lord, we have wronged ourselves; if You do not forgive us and have mercy on us, we will be among the losers',
    'الأعراف: ٢٣',
    'Al-A‘raf · 23',
  ),
  ShortDhikr(
    'رَبِّ أَعُوذُ بِكَ مِنْ هَمَزَاتِ الشَّيَاطِينِ',
    'My Lord, I seek refuge in You from the whisperings of the devils',
    'المؤمنون: ٩٧',
    'Al-Mu’minun · 97',
  ),
  ShortDhikr(
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ',
    'O Allah, I ask You for well-being in this world and the Hereafter',
    'رواه أبو داود وابن ماجه',
    'Abu Dawud & Ibn Majah',
    1,
    'سؤال العافية خير ما يُعطى العبد بعد اليقين',
  ),
  ShortDhikr(
    'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
    'O Allah, You are Pardoning and love to pardon, so pardon me',
    'رواه الترمذي',
    'Jami at-Tirmidhi',
    1,
    'دعاء ليلة القدر وسؤال العفو',
  ),
  ShortDhikr(
    'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ',
    'O Allah, help me to remember You, thank You and worship You well',
    'رواه أبو داود والنسائي',
    'Abu Dawud & an-Nasa’i',
    1,
    'وصية النبي ﷺ لمعاذ دبر كل صلاة',
  ),
];

/// Short enough for the side capsule (one or two lines).
List<ShortDhikr> get sideAdhkar => [
  for (final d in shortAdhkar)
    if (d.ar.length <= 60) d,
];
