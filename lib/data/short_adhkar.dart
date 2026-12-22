import 'adhkar_meanings.dart';
import 'dhikr_kind.dart';
import 'hisn_takhrij.dart';
import 'isnad.dart';
import 'hijri_virtues.dart';
import 'l10n.dart';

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
  /// T-50: the meaning in the app language — the Hisn al-Muslim translation
  /// when this exact dhikr is in the book in that language ([AdhkarMeanings]),
  /// else the app's own short English line (cleaner than the book's English,
  /// which carries notes like «(one hundred times)»). Null in Arabic.
  AdhkarMeaning? get meaning {
    if (!L10n.isEn) return null;
    final m = AdhkarMeanings.of(ar);
    if (m != null && L10n.lang != 'en' && m.lang == L10n.lang) return m;
    return AdhkarMeaning(en, '', 'en');
  }

  /// The capsule's second line in the app language: the meaning when the
  /// app is not in Arabic, the virtue / ayah reference ([sideMeta]) in Arabic.
  String get sideLine => meaning?.text ?? sideMeta;

  /// The capsule's first line: the native capsule (SideDhikr.kt) keeps at
  /// most 160 characters, so a longer hadith is cut here at a word with «…»
  /// instead of mid-word there.
  String get capsuleText {
    const max = 160;
    if (ar.length <= max) return ar;
    var cut = ar.substring(0, max - 2);
    final sp = cut.lastIndexOf(' ');
    if (sp > max ~/ 2) cut = cut.substring(0, sp);
    cut = cut.replaceAll(RegExp(r'[\s.،…«]+$'), '');
    return '$cut…${ar.trimLeft().startsWith('«') || ar.contains('· «') ? '»' : ''}';
  }

  /// T-66: «حسنه الألباني» as the book's footnote writes it, or ''.
  String get isnadWord => isnadBrief(
    src,
    takhrij: HisnTakhrij.of(ar),
    grading: HisnTakhrij.gradingOf(ar),
  );

  /// The capsule's second line: kind · isnad · meaning/virtue. The native
  /// capsule shows it on 2 lines ending in «…», so the short words go first.
  String get capsuleLine => [
    kindOf(ar, source: src).label,
    isnadWord,
    sideLine.trim(),
  ].where((x) => x.isNotEmpty).join(L10n.sep);

  String get sideMeta {
    if (virtue != null && virtue!.trim().isNotEmpty) return virtue!;
    final colon = src.indexOf(':');
    if (colon > 0) {
      final surah = src.substring(0, colon).trim();
      final ayah = src.substring(colon + 1).trim();
      final kind = ayah.contains('–') || ayah.contains('-') ? 'الآيتان' : 'آية';
      return 'سورة $surah · $kind $ayah';
    }
    return src;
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
  ShortDhikr(
    'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    'Unquestionably, by the remembrance of Allah hearts are assured',
    'الرعد: ٢٨',
    'Ar-Ra‘d · 28',
  ),
  ShortDhikr(
    'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ',
    'So remember Me; I will remember you. And be grateful to Me and do not deny Me',
    'البقرة: ١٥٢',
    'Al-Baqarah · 152',
  ),
  ShortDhikr(
    'إِنَّ مَعَ الْعُسْرِ يُسْرًا',
    'Indeed, with hardship will be ease',
    'الشرح: ٦',
    'Ash-Sharh · 6',
  ),
  ShortDhikr(
    'وَمَنْ يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ',
    'And whoever relies upon Allah – then He is sufficient for him',
    'الطلاق: ٣',
    'At-Talaq · 3',
  ),
  ShortDhikr(
    'وَهُوَ مَعَكُمْ أَيْنَ مَا كُنْتُمْ',
    'And He is with you wherever you are',
    'الحديد: ٤',
    'Al-Hadid · 4',
  ),
  ShortDhikr(
    'رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنْتَ السَّمِيعُ الْعَلِيمُ',
    'Our Lord, accept from us; indeed You are the All-Hearing, the All-Knowing',
    'البقرة: ١٢٧',
    'Al-Baqarah · 127',
  ),
  ShortDhikr(
    'رَبِّ لَا تَذَرْنِي فَرْدًا وَأَنْتَ خَيْرُ الْوَارِثِينَ',
    'My Lord, do not leave me alone, while You are the best of inheritors',
    'الأنبياء: ٨٩',
    'Al-Anbiya · 89',
  ),
  ShortDhikr(
    'وَقُلْ رَبِّ أَدْخِلْنِي مُدْخَلَ صِدْقٍ وَأَخْرِجْنِي مُخْرَجَ صِدْقٍ',
    'And say, My Lord, cause me to enter a sound entrance and exit a sound exit',
    'الإسراء: ٨٠',
    'Al-Isra · 80',
  ),
  ShortDhikr(
    'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ',
    'O Ever-Living, O Sustainer, in Your mercy I seek relief',
    'رواه الترمذي وحسّنه الألباني',
    'At-Tirmidhi (Hasan)',
    1,
    'كان النبي ﷺ يكثر منه إذا حزبه أمر',
  ),
  ShortDhikr(
    'حَسْبِيَ اللَّهُ وَنِعْمَ الْوَكِيلُ',
    'Allah is sufficient for me, and He is the best Disposer of affairs',
    'رواه البخاري',
    'Sahih al-Bukhari',
    1,
    'قالها إبراهيم عليه السلام في النار ومحمد ﷺ عند الكرب',
  ),
  ShortDhikr(
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيَّ الْقَيُّومَ وَأَتُوبُ إِلَيْهِ',
    'I seek forgiveness of Allah the Almighty, the Ever-Living, the Sustainer, and repent to Him',
    'رواه أبو داود والترمذي',
    'Abu Dawud & at-Tirmidhi',
    1,
    'من قالها غُفر له وإن كان فرّ من الزحف',
  ),
  ShortDhikr(
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا وَرِزْقًا طَيِّبًا وَعَمَلًا مُتَقَبَّلًا',
    'O Allah, I ask You for beneficial knowledge, pure provision, and accepted deeds',
    'رواه ابن ماجه',
    'Ibn Majah (Sahih)',
    1,
    'كان النبي ﷺ يدعو بها بعد صلاة الفجر',
  ),
  ShortDhikr(
    'سُبْحَانَ اللَّهِ الْعَظِيمِ وَبِحَمْدِهِ',
    'Glory be to Allah the Almighty and praise Him',
    'رواه الترمذي',
    'At-Tirmidhi (Sahih)',
    1,
    'من قالها غُرست له نخلة في الجنة',
  ),
  ShortDhikr(
    'اللَّهُمَّ فَقِّهْنِي فِي الدِّينِ',
    'O Allah, grant me understanding of the religion',
    'متفق عليه',
    'Bukhari & Muslim',
    1,
    'دعاء النبي ﷺ لابن عباس رضي الله عنه',
  ),
  ShortDhikr(
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ حُبَّكَ وَحُبَّ مَنْ يُحِبُّكَ',
    'O Allah, I ask You for Your love and the love of those who love You',
    'رواه الترمذي',
    'At-Tirmidhi',
    1,
    'من جوامع دعاء النبي ﷺ وداود عليه السلام',
  ),
  ShortDhikr(
    'اللَّهُمَّ اغْفِرْ لِي ذَنْبِي كُلَّهُ دِقَّهُ وَجِلَّهُ',
    'O Allah, forgive me all my sins, small and great',
    'صحيح مسلم',
    'Sahih Muslim',
    1,
    'دعاء جامع للمغفرة في السجود',
  ),
  ShortDhikr(
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ',
    'O Allah, send prayers upon Muhammad and the family of Muhammad',
    'متفق عليه',
    'Bukhari & Muslim',
    1,
    'صلاة كاملة ترفع عشر درجات وتُكتب بها عشر حسنات',
  ),
  ShortDhikr(
    'اللَّهُمَّ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ',
    'O Allah, rectify all my affairs and do not leave me to myself even a blink',
    'رواه أبو داود وحسّنه الألباني',
    'Abu Dawud (Hasan)',
    1,
    'دعاء المضطر والمكروب في كل وقت',
  ),
  ShortDhikr(
    'رَبِّ اغْفِرْ لِي وَارْحَمْنِي وَتُبْ عَلَيَّ',
    'My Lord, forgive me, have mercy on me, and accept my repentance',
    'رواه أبو داود والنسائي',
    'Abu Dawud & an-Nasa’i',
    1,
    'ذكر جامع لطلب المغفرة والرحمة والتوبة',
  ),
];

/// Short enough for the side capsule (one or two lines), plus dynamic
/// virtues of the current or upcoming blessed Hijri month.
List<ShortDhikr> get sideAdhkar => sideAdhkarFor(DateTime.now());

/// Diversified side-capsule pool interleaved with blessed Hijri months, sacred
/// days/times (Friday, Mon/Thu, White Days, Duha), and Qur'an/Dhikr reminders.
List<ShortDhikr> sideAdhkarFor(DateTime date, {int adjust = 0}) {
  final base = <ShortDhikr>[
    for (final d in shortAdhkar)
      if (d.ar.length <= 68) d,
  ];
  final out = <ShortDhikr>[...base];
  final extra = <ShortDhikr>[];

  final hi = hijriMonthHighlight(date, adjust: adjust);
  if (hi != null) {
    final m = hi.info;
    for (final e in m.entries) {
      extra.add(
        ShortDhikr(
          hi.isCurrent
              ? 'شهر ${m.nameAr} · ${e.proofAr}'
              : 'قريباً شهر ${m.nameAr} · ${e.proofAr}',
          hi.isCurrent
              ? '${m.nameEn} · ${e.proofEn}'
              : '${m.nameEn} soon · ${e.proofEn}',
          e.sourceAr,
          e.sourceEn,
          1,
          '${e.virtueAr} (${e.sourceAr})',
        ),
      );
    }
  }

  for (final dt in dayAndTimeVirtues(date, adjust: adjust)) {
    extra.add(
      ShortDhikr(
        '${dt.tagAr} · ${dt.entry.proofAr}',
        '${dt.tagEn} · ${dt.entry.proofEn}',
        dt.entry.sourceAr,
        dt.entry.sourceEn,
        1,
        '${dt.entry.virtueAr} (${dt.entry.sourceAr})',
      ),
    );
  }

  // Qur'an & avoiding neglect reminders for floating Side Dhikr
  extra.add(
    const ShortDhikr(
      'احذر هجر القرآن · ﴿وَقَالَ الرَّسُولُ يَا رَبِّ إِنَّ قَوْمِي اتَّخَذُوا هَٰذَا الْقُرْآنَ مَهْجُورًا﴾',
      'Do not forsake the Qur’an · “My Lord, indeed my people took this Qur’an as neglected.”',
      'سورة الفرقان: ٣٠',
      'Al-Furqan 30',
      1,
      'افتح وردك ولو آيات قليلة · الفرقان: ٣٠',
    ),
  );

  for (var i = 0; i < extra.length; i++) {
    final pos = i == 0
        ? (out.length > 2 ? 2 : out.length)
        : ((i * (out.length ~/ (extra.length + 1))) + 3).clamp(0, out.length);
    out.insert(pos, extra[i]);
  }
  return out;
}
