import '../data/l10n.dart';

/// Authentic curated data backing «واحة الخير والسُّنن» (22 beneficial Islamic tools
/// and community-good guides anchored strictly in the Qur'an and Sahih Sunnah).

class RawatibItem {
  const RawatibItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.rakahs,
    required this.whenAr,
    required this.whenEn,
  });
  final String id;
  final String nameAr, nameEn;
  final int rakahs;
  final String whenAr, whenEn;
  String get name => L10n.tr(nameAr, nameEn);
  String get whenLabel => L10n.tr(whenAr, whenEn);
}

const rawatibPrayers = <RawatibItem>[
  RawatibItem(
    id: 'fajr_pre',
    nameAr: 'سُنّة الفجر القبلية',
    nameEn: 'Before Fajr',
    rakahs: 2,
    whenAr: 'ركعتان قبل صلاة الفجر (خيرٌ من الدنيا وما فيها)',
    whenEn: '2 rak‘ahs before Fajr (“Better than the world and what it holds”)',
  ),
  RawatibItem(
    id: 'dhuhr_pre',
    nameAr: 'سُنّة الظهر القبلية',
    nameEn: 'Before Dhuhr',
    rakahs: 4,
    whenAr: 'أربع ركعات (مثنى مثنى) قبل الظهر',
    whenEn: '4 rak‘ahs (2 + 2) before Dhuhr',
  ),
  RawatibItem(
    id: 'dhuhr_post',
    nameAr: 'سُنّة الظهر البعدية',
    nameEn: 'After Dhuhr',
    rakahs: 2,
    whenAr: 'ركعتان بعد صلاة الظهر',
    whenEn: '2 rak‘ahs after Dhuhr',
  ),
  RawatibItem(
    id: 'maghrib_post',
    nameAr: 'سُنّة المغرب البعدية',
    nameEn: 'After Maghrib',
    rakahs: 2,
    whenAr: 'ركعتان بعد صلاة المغرب',
    whenEn: '2 rak‘ahs after Maghrib',
  ),
  RawatibItem(
    id: 'isha_post',
    nameAr: 'سُنّة العشاء البعدية',
    nameEn: 'After Isha',
    rakahs: 2,
    whenAr: 'ركعتان بعد صلاة العشاء',
    whenEn: '2 rak‘ahs after Isha',
  ),
];

/// Curated 99 Beautiful Names of Allah (الأشهر في التراث وكتاب السنن) with concise meanings.
const asmaAlHusna =
    <(String name, String en, String meaningAr, String meaningEn)>[
      (
        'الله',
        'Allah',
        'الاسم الأعظم الجامع لصفات الألوهية والكمال',
        'The One True God, Worthy of all worship',
      ),
      (
        'الرَّحْمَنُ',
        'Ar-Rahman',
        'ذو الرحمة الواسعة الشاملة لجميع الخلق',
        'The Most Merciful whose mercy encompasses all',
      ),
      (
        'الرَّحِيمُ',
        'Ar-Rahim',
        'الذي يوصل رحمته الخاصة بالمؤمنين',
        'The Bestower of special mercy to believers',
      ),
      (
        'الْمَلِكُ',
        'Al-Malik',
        'صاحب الملك التام والتصرف المطلق في الكون',
        'The Sovereign Lord of all dominion',
      ),
      (
        'الْقُدُّوسُ',
        'Al-Quddus',
        'المُنزّه عن كل نقص وعيب',
        'The Pure One free of every imperfection',
      ),
      (
        'السَّلَامُ',
        'As-Salam',
        'السالم من كل نقص وواهب الأمان والطمأنينة',
        'The Source of Peace and safety',
      ),
      (
        'الْمُؤْمِنُ',
        'Al-Mu’min',
        'المُصدّق لرسله والواهب للأمن لخلقه',
        'The Giver of security and faith',
      ),
      (
        'الْمُهَيْمِنُ',
        'Al-Muhaymin',
        'الرقيب الحافظ الشاهد على كل شيء',
        'The Guardian and Witness over everything',
      ),
      (
        'الْعَزِيزُ',
        'Al-Aziz',
        'الغالب القوي الذي لا يُقهر ولا يُغلب',
        'The Almighty, Invincible in power',
      ),
      (
        'الْجَبَّارُ',
        'Al-Jabbar',
        'الذي يجبر القلوب المنكسرة ويُنفّذ مشيئته',
        'The Restorer of broken hearts, Irresistible',
      ),
      (
        'الْمُتَكَبِّرُ',
        'Al-Mutakabbir',
        'العظيم المتعالي عن صفات المخلوقين',
        'The Supreme in greatness above creation',
      ),
      (
        'الْخَالِقُ',
        'Al-Khaliq',
        'المُبدع للكون من العدم على غير مثال',
        'The Creator of everything out of nothing',
      ),
      (
        'الْبَارِئُ',
        'Al-Bari’',
        'الذي أوجد الخلق متمايزين بإتقان وتناسق',
        'The Evolver who shapes all things in harmony',
      ),
      (
        'الْمُصَوِّرُ',
        'Al-Musawwir',
        'الذي أعطى كل مخلوق صورته وهيئته الخاصة',
        'The Fashioner of every form and beauty',
      ),
      (
        'الْغَفَّارُ',
        'Al-Ghaffar',
        'كثير المغفرة والستر لذنوب التائبين',
        'The Repeatedly Forgiving of returning servants',
      ),
      (
        'الْقَهَّارُ',
        'Al-Qahhar',
        'الذي خضعت له الرقاب وذلّت له المخلوقات',
        'The Subduer to whom all creation bows',
      ),
      (
        'الْوَهَّابُ',
        'Al-Wahhab',
        'كثير العطايا والمنح بلا حساب ولا عوض',
        'The Endless Giver of gifts without return',
      ),
      (
        'الرَّزَّاقُ',
        'Ar-Razzaq',
        'المتكفل بأرزاق جميع المخلوقات وأقواتها',
        'The Sustainer providing for every creature',
      ),
      (
        'الْفَتَّاحُ',
        'Al-Fattah',
        'الذي يفتح أبواب الرزق والرحمة والفرج',
        'The Opener of mercy, provision, and relief',
      ),
      (
        'الْعَلِيمُ',
        'Al-Alim',
        'المحيط علمه بكل ظاهر وباطن وماضٍ ومستقبل',
        'The All-Knowing of everything seen and hidden',
      ),
      (
        'الْقَابِضُ',
        'Al-Qabid',
        'الذي يقبض الأرواح والأرزاق بحكمته وعدله',
        'The Withholder by perfect wisdom',
      ),
      (
        'الْبَاسِطُ',
        'Al-Basit',
        'الذي يوسع الرزق والرحمة وانشراح الصدور',
        'The Expander of hearts and provision',
      ),
      (
        'الْخَافِضُ',
        'Al-Khafid',
        'الذي يخفض الظالمين والمتكبرين بعدله',
        'The Abaser of tyranny and arrogance',
      ),
      (
        'الرَّافِعُ',
        'Ar-Rafi’',
        'الذي يرفع أهل الإيمان والعلم والتقوى',
        'The Exalter of the faithful and humble',
      ),
      (
        'الْمُعِزُّ',
        'Al-Mu’izz',
        'الذي يهب العزة والرفعة لمن يشاء بطاعته',
        'The Giver of honor through obedience',
      ),
      (
        'الْمُذِلُّ',
        'Al-Mudhill',
        'الذي يذل من عاداه وتكبر عن أمره',
        'The Humbler of arrogance and falsehood',
      ),
      (
        'السَّمِيعُ',
        'As-Sami’',
        'الذي يسمع كل دعاء ونجوى في السر والعلن',
        'The All-Hearing of every whisper and prayer',
      ),
      (
        'الْبَصِيرُ',
        'Al-Basir',
        'الذي يرى دبيب النمل ويجازي على كل عمل',
        'The All-Seeing of every deed',
      ),
      (
        'الْحَكَمُ',
        'Al-Hakam',
        'القاضي العدل الذي لا يُردّ حكمه',
        'The Wise Judge whose decree stands',
      ),
      (
        'الْعَدْلُ',
        'Al-Adl',
        'المنزّه عن الظلم، يضع كل شيء في موضعه',
        'The Utterly Just in every decree',
      ),
      (
        'اللَّطِيفُ',
        'Al-Latif',
        'الرفيق بعباده الذي يسوق الخير من طرق خفية',
        'The Subtle and Kind behind every turn',
      ),
      (
        'الْخَبِيرُ',
        'Al-Khabir',
        'العالم ببواطن الأمور وخفايا النفوس',
        'The All-Aware of hidden realities',
      ),
      (
        'الْحَلِيمُ',
        'Al-Halim',
        'الذي لا يعاجل العصاة بالعقوبة ويمهلهم للتوبة',
        'The Forbearing who grants time to repent',
      ),
      (
        'الْعَظِيمُ',
        'Al-Azim',
        'البالغ منتهى العظمة والجلال في ذاته وصفاته',
        'The Magnificent in majesty and essence',
      ),
      (
        'الْغَفُورُ',
        'Al-Ghafur',
        'الواسع المغفرة الذي يمحو الذنوب ويبدلها حسنات',
        'The All-Forgiving who pardons and conceals',
      ),
      (
        'الشَّكُورُ',
        'Ash-Shakur',
        'الذي يضاعف العمل القليل ويثيب عليه كثيراً',
        'The Appreciative who multiplies small good',
      ),
      (
        'الْعَلِيُّ',
        'Al-Ali',
        'الرفيع فوق كل شيء قدراً وقهراً وذاتاً',
        'The Most High above all creation',
      ),
      (
        'الْكَبِيرُ',
        'Al-Kabir',
        'الأجلّ والأعظم من كل عظيم سواه',
        'The Greatest beyond all comparison',
      ),
      (
        'الْحَفِيظُ',
        'Al-Hafiz',
        'الحافظ لعباده والكاتب لأعمالهم لا يضل شيء عنده',
        'The Preserver protecting faith and life',
      ),
      (
        'الْمُقِيتُ',
        'Al-Muqit',
        'المقتدر الموصل لكل نفس قُوتها وما يقيمها',
        'The Maintainer nourishing every soul',
      ),
      (
        'الْحَسِيبُ',
        'Al-Hasib',
        'الكافي لمن توكل عليه والمحاسب لكل عامل',
        'The Reckoner and Sufficient for those who rely on Him',
      ),
      (
        'الْجَلِيلُ',
        'Al-Jalil',
        'المتصف بجلال الكمال وعظمة الصفات',
        'The Majestic in perfection',
      ),
      (
        'الْكَرِيمُ',
        'Al-Karim',
        'الجواد المعطي بسخاء بلا سؤال ولا منّ',
        'The Generous Giver without limit',
      ),
      (
        'الرَّقِيبُ',
        'Ar-Raqib',
        'المطلع الحاضر الذي لا يغفل عن مثقال ذرة',
        'The Watchful Observer over every heart',
      ),
      (
        'الْمُجِيبُ',
        'Al-Mujib',
        'القريب الذي يجيب دعوة الداعي والمضطر',
        'The Responsive to every sincere call',
      ),
      (
        'الْوَاسِعُ',
        'Al-Wasi’',
        'الواسع رحمته وعلمه ومغفرته ورزقه',
        'The All-Encompassing in mercy and knowledge',
      ),
      (
        'الْحَكِيمُ',
        'Al-Hakim',
        'المُتقن لتدبيره وشرعه على أبلغ وجوه الصواب',
        'The Perfectly Wise in command and design',
      ),
      (
        'الْوَدُودُ',
        'Al-Wadud',
        'المحب لعباده الصالحين والمحبوب في قلوبهم',
        'The Loving whose affection fills pure hearts',
      ),
      (
        'الْمَجِيدُ',
        'Al-Majid',
        'عظيم الشرف والمجد والفضل على خلقه',
        'The Most Glorious in honor and bounty',
      ),
      (
        'الْبَاعِثُ',
        'Al-Ba’ith',
        'باعث الموتى يوم القيامة وباعث الرسل بالهداية',
        'The Resurrector of souls and renewal',
      ),
      (
        'الشَّهِيدُ',
        'Ash-Shahid',
        'الشاهد الحاضر المطلع على جميع الأفعال',
        'The Ever-Present Witness over everything',
      ),
      (
        'الْحَقُّ',
        'Al-Haqq',
        'الثابت وجوده، وعده حق ولقاؤه حق',
        'The Absolute Truth whose promise is true',
      ),
      (
        'الْوَكِيلُ',
        'Al-Wakil',
        'الموكل إليه التدبير والكفيل بأمر المتوكلين',
        'The Disposer of Affairs for the trusting',
      ),
      (
        'الْقَوِيُّ',
        'Al-Qawi',
        'صاحب القوة المطلقة التي لا يعتريها ضعف',
        'The Possessor of Unfailing Strength',
      ),
      (
        'الْمَتِينُ',
        'Al-Matin',
        'شديد القوة والثبات لا يلحقه تعب ولا نصب',
        'The Firm and Steadfast without fatigue',
      ),
      (
        'الْوَلِيُّ',
        'Al-Wali',
        'الناصر والمُعين والمتولي لأمور أوليائه',
        'The Protecting Friend of the believers',
      ),
      (
        'الْحَمِيدُ',
        'Al-Hamid',
        'المستحق للحمد والثناء في كل حال',
        'The Praiseworthy in ease and hardship',
      ),
      (
        'الْمُحْصِي',
        'Al-Muhsi',
        'الذي أحصى كل شيء عدداً وعلماً',
        'The Enumerator accounting for every atom',
      ),
      (
        'الْمُبْدِئُ',
        'Al-Mubdi’',
        'الذي بدأ الخلق وأنشأه أول مرة',
        'The Originator who begins all creation',
      ),
      (
        'الْمُعِيدُ',
        'Al-Mu’id',
        'الذي يعيد الخلق بعد الموت للحساب',
        'The Restorer who brings life back',
      ),
      (
        'الْمُحْيِي',
        'Al-Muhyi',
        'واهب الحياة للأبدان والقلوب بالإيمان والغيث',
        'The Giver of Life to earth and hearts',
      ),
      (
        'الْمُمِيتُ',
        'Al-Mumit',
        'مقدّر الآجال وقابض الأرواح إذا انقضى الأجل',
        'The Ordainer of death by set term',
      ),
      (
        'الْحَيُّ',
        'Al-Hayy',
        'الباقي الدائم الحياة بلا بداية ولا نهاية',
        'The Ever-Living without beginning or end',
      ),
      (
        'الْقَيُّومُ',
        'Al-Qayyum',
        'القائم بنفسه والمُقيم لأمر كل السماوات والأرض',
        'The Self-Subsisting Sustainer of existence',
      ),
      (
        'الْوَاجِدُ',
        'Al-Wajid',
        'الغني الذي لا يعوزه شيء ولا يغيب عنه مطلوب',
        'The Resourceful who lacks nothing',
      ),
      (
        'الْمَاجِدُ',
        'Al-Majid',
        'عظيم القدر والمجد واسع العطاء',
        'The Noble and Illustrious in generosity',
      ),
      (
        'الْوَاحِدُ',
        'Al-Wahid',
        'المنفرد في ذاته وصفاته وألوهيته بلا شريك',
        'The One without partner or rival',
      ),
      (
        'الصَّمَدُ',
        'As-Samad',
        'المقصود في الحوائج والغني الذي يفتقر إليه كل شيء',
        'The Eternal Refuge sought by all',
      ),
      (
        'الْقَادِرُ',
        'Al-Qadir',
        'الذي لا يعجزه شيء في الأرض ولا في السماء',
        'The Able over all things effortlessly',
      ),
      (
        'الْمُقْتَدِرُ',
        'Al-Muqtadir',
        'عظيم القدرة النافذة في الكون كله',
        'The Omnipotent with full command',
      ),
      (
        'الْمُقَدِّمُ',
        'Al-Muqaddim',
        'يقدّم من يشاء في الدرجات والفضل بحكمته',
        'The Expediter who brings forward by wisdom',
      ),
      (
        'الْمُؤَخِّرُ',
        'Al-Mu’akhkhir',
        'يؤخّر ما يشاء وفق حكمته وعلمه المحيط',
        'The Delayer until the appointed hour',
      ),
      (
        'الْأَوَّلُ',
        'Al-Awwal',
        'السابق لكل شيء فليس قبله شيء',
        'The First before whom there is nothing',
      ),
      (
        'الْآخِرُ',
        'Al-Akhir',
        'الباقي بعد فناء كل شيء فليس بعده شيء',
        'The Last after whom all endures in Him',
      ),
      (
        'الظَّاهِرُ',
        'Az-Zahir',
        'العالي فوق كل شيء، الظاهرة آياته في الآفاق',
        'The Manifest through every sign in creation',
      ),
      (
        'الْبَاطِنُ',
        'Al-Batin',
        'المحتجب عن الأبصار والمحيط بمكنونات الصدور',
        'The Hidden who knows the innermost heart',
      ),
      (
        'الْوَالِي',
        'Al-Wali',
        'المالك المتصرف في الكون كيف يشاء',
        'The Governor directing every affair',
      ),
      (
        'الْمُتَعَالِي',
        'Al-Muta’ali',
        'المنزّه عن صفات المخلوقين في علوّه وكبريائه',
        'The Most Exalted above all creation',
      ),
      (
        'الْبَرُّ',
        'Al-Barr',
        'كثير الإحسان واللطف والعطف على عباده',
        'The Source of Goodness and kindness',
      ),
      (
        'التَّوَّابُ',
        'At-Tawwab',
        'الذي يقبل توبة العائدين ويلهمهم الرجوع إليه',
        'The Acceptor of Repentance who invites return',
      ),
      (
        'الْمُنْتَقِمُ',
        'Al-Muntaqim',
        'الذي يأخذ الظالمين المعتدين بعدله بعد الإمهال',
        'The Avenger of injustice after warning',
      ),
      (
        'الْعَفُوُّ',
        'Al-Afuw',
        'الذي يمحو أثر الذنب كأنه لم يكن',
        'The Pardoner who erases sins completely',
      ),
      (
        'الرَّؤُوفُ',
        'Ar-Ra’uf',
        'الشديد الرحمة والرأفة بالضعفاء والتائبين',
        'The Most Compassionate toward His servants',
      ),
      (
        'مَالِكُ الْمُلْكِ',
        'Malik-ul-Mulk',
        'المتصرف في الملك يؤتي ملكه من يشاء',
        'Owner of All Sovereignty and dominion',
      ),
      (
        'ذُو الْجَلَالِ وَالْإِكْرَامِ',
        'Dhul-Jalali wal-Ikram',
        'صاحب العظمة التي يُجلّ لأجلها، والكرم الواسع',
        'Lord of Majesty and Generosity',
      ),
      (
        'الْمُقْسِطُ',
        'Al-Muqsit',
        'العادل المنصف الذي ينتصف للمظلوم من الظالم',
        'The Equitable who establishes justice',
      ),
      (
        'الْجَامِعُ',
        'Al-Jami’',
        'الجامع للخلق ليوم لا ريب فيه وجامع القلوب',
        'The Gatherer of humanity and hearts',
      ),
      (
        'الْغَنِيُّ',
        'Al-Ghani',
        'الغني بذاته عن كل العالمين',
        'The Self-Sufficient in need of none',
      ),
      (
        'الْمُغْنِي',
        'Al-Mughni',
        'الذي يغني عباده من فضله ويرضى نفوسهم',
        'The Enricher of souls and livelihoods',
      ),
      (
        'الْمَانِعُ',
        'Al-Mani’',
        'الذي يمنع الأذى والضرر أو يمنع لحكمة يرحم بها',
        'The Preventer of harm out of mercy',
      ),
      (
        'الضَّارُّ',
        'Ad-Darr',
        'المقدّر للابتلاء لحكمة وتكفير ذنب وتمحيص',
        'The Ordainer of trials for wisdom and elevation',
      ),
      (
        'النَّافِعُ',
        'An-Nafi’',
        'الذي ييسّر النفع والخير والبركة حيث يشاء',
        'The Benefactor source of all good',
      ),
      (
        'النُّورُ',
        'An-Nur',
        'نور السماوات والأرض وهادي القلوب بكتابه',
        'The Light illuminating skies and hearts',
      ),
      (
        'الْهَادِي',
        'Al-Hadi',
        'المرشد لدين الحق والدالّ على صراطه المستقيم',
        'The Guide leading hearts to clarity',
      ),
      (
        'الْبَدِيعُ',
        'Al-Badi’',
        'المُنشئ البديع بلا مثال سابق',
        'The Incomparable Originator of beauty',
      ),
      (
        'الْبَاقِي',
        'Al-Baqi',
        'الدائم الوجود الذي لا يطرأ عليه فناء',
        'The Everlasting whose Face remains',
      ),
      (
        'الْوَارِثُ',
        'Al-Warith',
        'الباقي بعد فناء المخلوقات وإليه ترجع الأمور',
        'The Inheritor to whom all returns',
      ),
      (
        'الرَّشِيدُ',
        'Ar-Rashid',
        'الذي تسير أفعاله وتدبيره على غاية الصواب والحكمة',
        'The Guide to the Right Path',
      ),
      (
        'الصَّبُورُ',
        'As-Sabur',
        'الذي لا يتعجل بالعقوبة ويقدر الأمور بأوقاتها',
        'The Patient who acts at the wisest time',
      ),
    ];

/// Verified Ruqyah Shar'iyyah selections from Qur'an and Sahih Sunnah (zero superstition).
const ruqyahItems =
    <
      (
        String titleAr,
        String titleEn,
        String textAr,
        String textEn,
        String sourceAr,
        String sourceEn,
      )
    >[
      (
        'سورة الفاتحة',
        'Surah Al-Fatihah',
        '﴿بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ۝ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۝ الرَّحْمَٰنِ الرَّحِيمِ ۝ مَالِكِ يَوْمِ الدِّينِ ۝ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۝ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۝ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ﴾',
        'The Opening — seven oft-repeated verses revealed as healing and guidance.',
        'سورة الفاتحة، صحيح البخاري (٥٠٠٧)',
        'Al-Fatihah · Bukhari (5007)',
      ),
      (
        'آية الكرسي',
        'Ayat al-Kursi',
        '﴿اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ... وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ﴾',
        'The greatest verse in the Qur’an — protection throughout the day and night.',
        'البقرة: ٢٥٥، البخاري (٢٣١١)',
        'Al-Baqarah 255 · Bukhari (2311)',
      ),
      (
        'أواخر سورة البقرة',
        'Last Two Verses of Al-Baqarah',
        '﴿آمَنَ الرَّسُولُ بِمَا أُنزِلَ إِلَيْهِ مِن رَّبِّهِ وَالْمُؤْمِنُونَ... لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا... رَبَّنَا لَا تُؤَاخِذْنَا إِن نَّسِينَا أَوْ أَخْطَأْنَا﴾',
        'Whoever recites the last two verses of Al-Baqarah at night, they will suffice him.',
        'البقرة: ٢٨٥–٢٨٦، متفق عليه',
        'Al-Baqarah 285-286 · Bukhari & Muslim',
      ),
      (
        'المُعَوِّذَات الثلاث (الإخلاص والفلق والناس)',
        'Al-Ikhlas, Al-Falaq & An-Nas',
        'قراءة سورة الإخلاص والفلق والناس ثلاث مرات مع المسح على الجسد.',
        'Recite Al-Ikhlas, Al-Falaq & An-Nas three times.',
        'متفق عليه: البخاري (٥٠١٧)',
        'Bukhari (5017) & Muslim',
      ),
      (
        'دعاء الشفاء النبوي',
        'Prophetic Du’a for Healing',
        '«أَذْهِبِ الْبَاسَ رَبَّ النَّاسِ، اشْفِ وَأَنْتَ الشَّافِي، لَا شِفَاءَ إِلَّا شِفَاؤُكَ، شِفَاءً لَا يُغَادِرُ سَقَمًا» (٣ مرات)',
        '“Remove the harm, O Lord of mankind, heal for You are the Healer; no healing leaves no trace of illness except Yours.”',
        'متفق عليه: البخاري (٥٧٤٣) ومسلم (٢١٩١)',
        'Bukhari (5743) & Muslim (2191)',
      ),
      (
        'الرقية باسم الله',
        'Prophetic Ruqyah (Jibril’s Du’a)',
        '«بِسْمِ اللَّهِ أَرْقِيكَ، مِنْ كُلِّ شَيْءٍ يُؤْذِيكَ، مِنْ شَرِّ كُلِّ نَفْسٍ أَوْ عَيْنِ حَاسِدٍ، اللَّهُ يَشْفِيكَ، بِسْمِ اللَّهِ أَرْقِيكَ»',
        '“In the name of Allah I perform Ruqyah for you from everything harming you, from every soul or envious eye; Allah heals you.”',
        'صحيح مسلم (٢١٨٦)',
        'Sahih Muslim (2186)',
      ),
      (
        'دعاء الألم في الجسد',
        'When Feeling Physical Pain',
        'تضع يدك على موضع الألم وتقول: «بِسْمِ اللَّهِ» (٣ مرات) ثم: «أَعُوذُ بِاللَّهِ وَقُدْرَتِهِ مِنْ شَرِّ مَا أَجِدُ وَأُحَاذِرُ» (٧ مرات)',
        'Place your hand on the pain, say Bismillah (3x), then seek refuge in Allah and His power from the evil of what you feel (7x).',
        'صحيح مسلم (٢٢٠٢)',
        'Sahih Muslim (2202)',
      ),
    ];

/// Daily calm Duas for distress, sadness, anger, and sleeplessness.
const calmDuas =
    <(String tagAr, String tagEn, String textAr, String textEn, String src)>[
      (
        'دعاء الكرب الشديد',
        'In Severe Distress',
        '«لَا إِلَهَ إِلَّا اللَّهُ الْعَظِيمُ الْحَلِيمُ، لَا إِلَهَ إِلَّا اللَّهُ رَبُّ الْعَرْشِ الْعَظِيمِ، لَا إِلَهَ إِلَّا اللَّهُ رَبُّ السَّمَاوَاتِ وَرَبُّ الْأَرْضِ وَرَبُّ الْعَرْشِ الْكَرِيمِ»',
        '“There is no deity except Allah, the Magnificent, the Forbearing; Lord of the Great Throne and of the heavens and earth.”',
        'متفق عليه: البخاري (٦٣٤٦) ومسلم (٢٧٣٠)',
      ),
      (
        'دعاء الهمّ والحزن',
        'For Anxiety & Sorrow',
        '«اللَّهُمَّ إِنِّي عَبْدُكَ، ابْنُ عَبْدِكَ، ابْنُ أَمَتِكَ، نَاصِيَتِي بِيَدِكَ، مَاضٍ فِيَّ حُكْمُكَ، عَدْلٌ فِيَّ قَضَاؤُكَ... أَنْ تَجْعَلَ الْقُرْآنَ رَبِيعَ قَلْبِي، وَنُورَ صَدْرِي، وَجِلَاءَ حُزْنِي، وَذَهَابَ هَمِّي»',
        '“O Allah, make the Qur’an the spring of my heart, light of my chest, clearing of my grief, and removal of my worry.”',
        'مسند أحمد (٣٧١٢)، الألباني: صحيح',
      ),
      (
        'دعاء ذي النون (لتفريج الهم)',
        'Du’a of Yunus (Relief)',
        '«لَا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ»',
        '“There is no deity except You; exalted are You. Indeed, I have been of the wrongdoers.”',
        'الأنبياء: ٨٧، الترمذي (٣٥٠٥)، الحاكم: صحيح الإسناد',
      ),
      (
        'عند الفزع والأرق ليلاً',
        'During Sleeplessness or Fear',
        '«أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ غَضَبِهِ وَعِقَابِهِ وَشَرِّ عِبَادِهِ، وَمِنْ هَمَزَاتِ الشَّيَاطِينِ وَأَنْ يَحْضُرُونِ»',
        '“I seek refuge in the perfect words of Allah from His anger, punishment, the evil of His servants, and whisperings of devils.”',
        'أبو داود (٣٨٩٣) والترمذي (٣٥٢٨)، الألباني: حسن لغيره',
      ),
      (
        'الاستغفار واللجوء عند الغضب',
        'When Angry or Agitated',
        '«أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ» + السكوت وتغيير الهيئة (الجلوس أو الاضطجاع) والوضوء.',
        'Say “A‘udhu billahi min ash-shaytan ir-rajim”, pause, sit down, and perform Wudu.',
        'البخاري (٦١١٥) وأبو داود (٤٧٨٢)',
      ),
    ];

/// Common good & social/family ethics (الصالح العام وحقوق الناس في الإسلام).
const communityGoodTopics =
    <
      (
        String titleAr,
        String titleEn,
        String summaryAr,
        String summaryEn,
        String proofAr,
        String src,
      )
    >[
      (
        'إماطة الأذى عن الطريق ونظافة البيئة',
        'Removing Harm & Caring for Shared Spaces',
        'حماية المرافق والنظافة وإزالة أي أذى في الشوارع والممرات من صميم شعب الإيمان.',
        'Keeping streets, public paths, and shared spaces clean is a core branch of faith.',
        '«الْإِيمَانُ بِضْعٌ وَسَبْعُونَ شُعْبَةً... وَأَدْنَاهَا إِمَاطَةُ الْأَذَى عَنِ الطَّرِيقِ»',
        'صحيح مسلم (٣٥)',
      ),
      (
        'برّ الوالدين والدعاء لهما',
        'Honoring Parents & Supplicating for Them',
        'أعظم حقوق الخلق بعد توحيد الله، وبرّهما بالكلمة الطيبة والخدمة والدعاء حياً وميتاً.',
        'Honoring parents with gentleness, service, and prayer in life and after passing.',
        '﴿وَقُل رَّبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا﴾',
        'سورة الإسراء: ٢٤',
      ),
      (
        'الإحسان إلى الجار وكفّ الأذى عنه',
        'Kindness & Safety Toward Neighbors',
        'تفقد الجار، والهدية، والصمت عمّا يؤذيه في صوته أو طريقه من دلائل صدق الإيمان.',
        'Ensuring safety, kindness, and privacy for neighbors is tied directly to true faith.',
        '«مَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الْآخِرِ فَلْيُحْسِنْ إِلَى جَارِهِ»',
        'متفق عليه: البخاري (٦٠١٨) ومسلم (٤٧)',
      ),
      (
        'السعي في حوائج الناس وجبر الخواطر',
        'Helping People & Relieving Hardship',
        'قضاء حاجة مسلم أو إرشاد تائه أو تفريج كربة مكروب قد يفوق أجر الاعتكاف في المسجد النبوي.',
        'Walking in someone’s need or easing hardship carries immense reward.',
        '«لَأَنْ أَمْشِيَ مَعَ أَخٍ فِي حَاجَةٍ أَحَبُّ إِلَيَّ مِنْ أَنْ أَعْتَكِفَ فِي هَذَا الْمَسْجِدِ شَهْرًا»',
        'رواه الطبراني وحسّنه الألباني (صحيح الجامع ١٧٦)',
      ),
      (
        'حفظ اللسان والصدق والأمانة في العمل',
        'Integrity, Honest Work & Guarding Speech',
        'إتقان العمل وإعطاء الحقوق وعدم الغش أو الغيبة أمانة يُسأل عنها المسلم.',
        'Honesty, trustworthy work, fulfilling promises, and refraining from backbiting.',
        '«مَنْ غَشَّنَا فَلَيْسَ مِنَّا» · «إِنَّ اللَّهَ يُحِبُّ إِذَا عَمِلَ أَحَدُكُمْ عَمَلًا أَنْ يُتْقِنَهُ»',
        'مسلم (١٠١)، البيهقي (حسّنه الألباني)',
      ),
      (
        'الصدقة الجارية والعلم النافع',
        'Ongoing Charity & Beneficial Knowledge',
        'المساهمة في سقيا الماء، تعليم إنسان، زرع شجرة، أو بناء مرفق نافع يمتد أجره بعد الممات.',
        'Planting trees, sharing water, educating others, or aiding enduring public welfare.',
        '«إِذَا مَاتَ الْإِنْسَانُ انْقَطَعَ عَمَلُهُ إِلَّا مِنْ ثَلَاثٍ: صَدَقَةٍ جَارِيَةٍ، أَوْ عِلْمٍ يُنْتَفَعُ بِهِ، أَوْ وَلَدٍ صَالِحٍ يَدْعُو لَهُ»',
        'صحيح مسلم (١٦٣١)',
      ),
    ];

/// Authentic Friday checklist items.
const fridaySunan = <(String id, String ar, String en)>[
  ('ghusl', 'الاغتسال والتطيب والسواك', 'Ghusl, cleanliness & Siwak'),
  (
    'dress',
    'لبس أحسن الثياب والتبكير للمسجد',
    'Best clean clothes & arriving early',
  ),
  ('kahf', 'قراءة سورة الكهف', 'Reading Surah Al-Kahf'),
  (
    'salawat',
    'الإكثار من الصلاة على النبي ﷺ',
    'Multiplying Salawat upon the Prophet ﷺ',
  ),
  (
    'dua_hour',
    'تحري ساعة الإجابة بعد العصر',
    'Seeking the answered hour before Maghrib',
  ),
];

/// Daily Muhasabah (calm nightly self-reflection questions).
const muhasabahChecks = <(String id, String ar, String en)>[
  (
    'prayers_time',
    'أدّيت الصلوات في أوقاتها بخشوع؟',
    'Prayed today’s five on time with focus?',
  ),
  (
    'quran_wird',
    'قرأت وردي من القرآن ولم أهجره؟',
    'Read my Qur’an portion today?',
  ),
  (
    'adhkar_day',
    'حافظت على أذكار الصباح والمساء؟',
    'Kept morning and evening adhkar?',
  ),
  (
    'people_right',
    'صنت لساني وأحسنت لأهلي والناس؟',
    'Guarded my tongue & treated others kindly?',
  ),
  (
    'tawbah',
    'استغفرت الله وجدّدت التوبة قبل النوم؟',
    'Sought forgiveness & renewed repentance?',
  ),
];

/// Prayer & Worship Fiqh essentials (Istikharah, Sunnah types, Kaffarah).
const prayerGuides =
    <
      (
        String titleAr,
        String titleEn,
        String bodyAr,
        String bodyEn,
        String source,
      )
    >[
      (
        'صلاة الاستخارة ودعاؤها الكامل',
        'Salat al-Istikharah & Du’a',
        'تصلي ركعتين من غير الفريضة ثم تقول: «اللَّهُمَّ إِنِّي أَسْتَخِيرُكَ بِعِلْمِكَ، وَأَسْتَقْدِرُكَ بِقُدْرَتِكَ، وَأَسْأَلُكَ مِنْ فَضْلِكَ الْعَظِيمِ... اللَّهُمَّ إِنْ كُنْتَ تَعْلَمُ أَنَّ هَذَا الْأَمْرَ خَيْرٌ لِي فِي دِينِي وَمَعَاشِي وَعَاقِبَةِ أَمْرِي فَاقْدُرْهُ لِي وَيَسِّرْهُ لِي ثُمَّ بَارِكْ لِي فِيهِ...».',
        'Pray two voluntary rak‘ahs and recite the prophetic Istikharah du’a asking Allah’s guidance.',
        'صحيح البخاري (١١٦٢)',
      ),
      (
        'صلاة التوبة',
        'Prayer of Repentance',
        '«ما من عبدٍ يذنب ذنباً فيُحسن الطهور، ثم يقوم فيصلي ركعتين، ثم يستغفر الله، إلا غفر الله له».',
        'Perform Wudu well, pray two sincere rak‘ahs, and seek Allah’s forgiveness.',
        'أبو داود (١٥٢١) والترمذي، الألباني: صحيح',
      ),
      (
        'صلاة الوتر وقيام الليل',
        'Witr & Night Prayer',
        'صلاة الليل مثنى مثنى، فإذا خشيت الصبح أوترت بركعة واحدة. وأفضل وقتها في الثلث الأخير من الليل، ويجوز أوّل الليل لمن خاف ألا يقوم.',
        'Night prayer is two by two, sealed with one odd rak‘ah (Witr).',
        'متفق عليه: البخاري (٩٩٠) ومسلم (٧٤٩)',
      ),
      (
        'زكاة الفطر والفدية وكفارة اليمين (مقادير ميسّرة)',
        'Fitr Zakah, Fidyah & Oath Kaffarah (Brief Guide)',
        '• زكاة الفطر: صاع (نحو ٢.٥ – ٣ كجم) من غالب قوت البلد عن كل فرد، وتُخرج قبل صلاة العيد.\n• فدية العاجز الدائم عن الصيام: إطعام مسكين عن كل يوم.\n• كفارة اليمين: إطعام عشرة مساكين أو كسوتهم، فمن لم يجد فصيام ثلاثة أيام (المائدة: ٨٩).',
        'Zakat al-Fitr: 1 Sa‘ (~2.5-3kg staple food) before Eid prayer. Oath Kaffarah: feed 10 needy people, clothe them, or fast 3 days if unable.',
        'البخاري (١٥٠٣)، المائدة: ٨٩',
      ),
      (
        'التوبة النصوح وشروطها الثلاثة (والرابع في حقوق العباد)',
        'Sincere Repentance (Tawbah)',
        '١. الإقلاع عن الذنب فوراً.\n٢. الندم الصادق على ما فات.\n٣. العزم على عدم العودة إليه.\n٤. وإن كان حقاً لآدمي: ردّه إليه أو التحلّل منه بالمعروف.',
        '1. Stop the sin immediately. 2. Sincere remorse. 3. Firm resolve not to return. 4. Restore any human rights owed.',
        'التحريم: ٨، رياض الصالحين (النووي)',
      ),
      (
        'سنن الوضوء والمسح على الخفين والجوارب والتيمم',
        'Wudu Sunan, Wiping Socks & Tayammum',
        '• يستحب السواك والتسمية والبدء بالميامن وتخليل الأصابع والدعاء بعده: «أشهد أن لا إله إلا الله... اللهم اجعلني من التوابين واجعلني من المتطهرين» (مسلم ٢٣٤ والترمذي).\n• المسح للمقيم يوم وليلة وللمسافر ثلاثة أيام بلياليها إذا لبسهما على طهارة.\n• التيمم صعيداً طيباً لمن فقد الماء أو شقّ عليه مرضاً.',
        'Say Bismillah, begin on the right, recite the post-Wudu shahadah; wipe socks worn in purity 1 day (resident) / 3 days (traveler).',
        'صحيح مسلم (٢٣٤، ٢٧٦)',
      ),
    ];

/// Established virtues of specific Surahs with Surah numbers to open directly in Mushaf.
const surahVirtues =
    <
      (
        int surahNum,
        String nameAr,
        String nameEn,
        String virtueAr,
        String virtueEn,
        String src,
      )
    >[
      (
        2,
        'سورة البقرة',
        'Surah Al-Baqarah',
        '«اقْرَءُوا سُورَةَ الْبَقَرَةِ، فَإِنَّ أَخْذَهَا بَرَكَةٌ، وَتَرْكَهَا حَسْرَةٌ، وَلَا تَسْتَطِيعُهَا الْبَطَلَةُ»',
        'Reciting Al-Baqarah brings blessing and protection; abandoning it is regret.',
        'صحيح مسلم (٨٠٤)',
      ),
      (
        18,
        'سورة الكهف',
        'Surah Al-Kahf',
        '«مَنْ قَرَأَ سُورَةَ الْكَهْفِ فِي يَوْمِ الْجُمُعَةِ أَضَاءَ لَهُ مِنَ النُّورِ مَا بَيْنَ الْجُمُعَتَيْنِ» · وأول عشر آيات منها عصمة من الدجال.',
        'Light between two Fridays, and the first 10 ayahs protect from the Dajjal.',
        'الحاكم والبيهقي، مسلم (٨٠٩)',
      ),
      (
        67,
        'سورة المُلك',
        'Surah Al-Mulk',
        '«إِنَّ سُورَةً مِنَ الْقُرْآنِ ثَلَاثُونَ آيَةً شَفَعَتْ لِرَجُلٍ حَتَّى غُفِرَ لَهُ، وَهِيَ سُورَةُ تَبَارَكَ الَّذِي بِيَدِهِ الْمُلْكُ»',
        'Thirty ayahs that interceded for a person until he was forgiven.',
        'أبو داود (١٤٠٠) والترمذي (٢٨٩١)، الأعظمي: حسن',
      ),
      (
        112,
        'سورة الإخلاص',
        'Surah Al-Ikhlas',
        '«قُلْ هُوَ اللَّهُ أَحَدٌ تَعْدِلُ ثُلُثَ الْقُرْآنِ»',
        'Equals a third of the Qur’an in merit.',
        'صحيح البخاري (٥٠١٣) ومسلم (٨١١)',
      ),
      (
        113,
        'المُعوّذتان (الفلق والناس)',
        'Al-Falaq & An-Nas',
        '«أُنْزِلَ عَلَيَّ آيَاتٌ لَمْ يُرَ مِثْلُهُنَّ قَطُّ، الْمُعَوِّذَتَيْنِ»',
        'Unmatched verses of refuge revealed to the Prophet ﷺ.',
        'صحيح مسلم (٨١٤)',
      ),
    ];

/// Companions' 7-day division of the Qur’an («فَمِي بِشَوْق» — complete Qur’an every week).
const sahabah7DayHizbs =
    <
      (int dayNum, String nameAr, String nameEn, int startSurah, String rangeAr)
    >[
      (
        1,
        'اليوم الأول (ف): الفاتحة → النساء',
        'Day 1: Al-Fatihah → An-Nisa',
        1,
        'من سورة الفاتحة (١) إلى ختام سورة النساء (٤)',
      ),
      (
        2,
        'اليوم الثاني (م): المائدة → التوبة',
        'Day 2: Al-Ma’idah → At-Tawbah',
        5,
        'من سورة المائدة (٥) إلى ختام سورة التوبة (٩)',
      ),
      (
        3,
        'اليوم الثالث (ي): يونس → النحل',
        'Day 3: Yunus → An-Nahl',
        10,
        'من سورة يونس (١٠) إلى ختام سورة النحل (١٦)',
      ),
      (
        4,
        'اليوم الرابع (ب): الإسراء → الفرقان',
        'Day 4: Al-Isra → Al-Furqan',
        17,
        'من سورة الإسراء (١٧) إلى ختام سورة الفرقان (٢٥)',
      ),
      (
        5,
        'اليوم الخامس (ش): الشعراء → يس',
        'Day 5: Ash-Shu’ara → Ya-Sin',
        26,
        'من سورة الشعراء (٢٦) إلى ختام سورة يس (٣٦)',
      ),
      (
        6,
        'اليوم السادس (و): الصافات → الحجرات',
        'Day 6: As-Saffat → Al-Hujurat',
        37,
        'من سورة الصافات (٣٧) إلى ختام سورة الحجرات (٤٩)',
      ),
      (
        7,
        'اليوم السابع (ق): ق → الناس',
        'Day 7: Qaf → An-Nas',
        50,
        'من سورة ق (٥٠) إلى ختام المصحف الشريف (١١٤)',
      ),
    ];

/// Umrah & Hajj step-by-step concise authentic guide.
const umrahHajjSteps =
    <
      (
        String stepAr,
        String stepEn,
        String detailAr,
        String detailEn,
        String duaAr,
      )
    >[
      (
        '١. الإحرام من الميقات والتلبية',
        '1. Ihram at the Miqat & Talbiyah',
        'الاغتسال والتطيّب ولبس ثياب الإحرام عند الميقات، ثم نية العمرة: «لبيك اللهم عمرة».',
        'Purify at the Miqat, wear Ihram garments, and make intention: Labbayka Allahumma ‘Umrah.',
        '«لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ، لَبَّيْكَ لَا شَرِيكَ لَكَ لَبَّيْكَ، إِنَّ الْحَمْدَ وَالنِّعْمَةَ لَكَ وَالْمُلْكَ، لَا شَرِيكَ لَكَ» (متفق عليه)',
      ),
      (
        '٢. الطواف بالبيت سبعة أشواط',
        '2. Tawaf Around the Ka‘bah (7 Circuits)',
        'يبدأ من الحجر الأسود (والكعبة عن يساره) سبعة أشواط مع الذكر والدعاء، ثم صلاة ركعتين خلف المقام وشرب زمزم.',
        'Begin from the Black Stone counter-clockwise for 7 circuits, followed by 2 rak‘ahs behind Maqam Ibrahim.',
        'بين الركن اليماني والحجر الأسود: ﴿رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ﴾ (البقرة: ٢٠١)',
      ),
      (
        '٣. السعي بين الصفا والمروة (٧ أشواط)',
        '3. Sa‘i Between Safa & Marwah (7 Laps)',
        'يبدأ بالصفا ويقرأ: ﴿إِنَّ الصَّفَا وَالْمَرْوَةَ مِن شَعَائِرِ اللَّهِ﴾ ويستقبل القبلة ويدعو الله، حتى يُتم ٧ أشواط بالمروة.',
        'Start at Safa facing the Qiblah with remembrance and supplication until completing 7 laps at Marwah.',
        '«لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ، أَنْجَزَ وَعْدَهُ، وَنَصَرَ عَبْدَهُ، وَهَزَمَ الْأَحْزَابَ وَحْدَهُ» (صحيح مسلم ١٢١٨)',
      ),
      (
        '٤. الحلق أو التقصير (وإتمام الحج بعرفة ومنى)',
        '4. Shaving / Trimming (and Hajj Milestones)',
        'في العمرة يتحلل بالحلق أو التقصير. وفي الحج يتوجه ليوم التروية بمنى، ثم عرفة (٩ ذي الحجة)، فمزدلفة، فرمى الجمار والنحر وطواف الإفاضة.',
        'Complete ‘Umrah with trimming hair; Hajj proceeds to Mina, Day of ‘Arafah, Muzdalifah, Jamarat & Tawaf al-Ifadah.',
        'دعاء يوم عرفة: «لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ»',
      ),
    ];

/// Daily Prophetic Adab (eating, entering home/mosque, sneezing, greeting, road etiquette).
const dailySunnahAdab =
    <
      (String topicAr, String topicEn, String ruleAr, String ruleEn, String src)
    >[
      (
        'آداب الطعام والشراب',
        'Eating & Drinking Etiquette',
        'التسمية باليمين والأكل مما يليك، والشرب قاعداً ثلاثاً، والحمد بعد الفراغ: «الحمد لله الذي أطعمني هذا ورزقنيه من غير حول مني ولا قوة».',
        'Say Bismillah, eat with right hand, avoid blowing on hot food, and praise Allah afterward.',
        'متفق عليه، الترمذي (٣٤٥٨)',
      ),
      (
        'دخول البيت والخروج منه',
        'Leaving & Entering Home',
        'عند الخروج: «بسم الله، توكلت على الله، لا حول ولا قوة إلا بالله». وعند الدخول: السلام على أهل البيت والذكر.',
        'Upon leaving: Bismillah, tawakkaltu ‘alAllah. Upon entering: greet with Salam and remember Allah.',
        'أبو داود (٥٠٩٥)، مسلم (٢٠١٨)',
      ),
      (
        'آداب العطاس والتثاؤب',
        'Sneezing & Yawning',
        'إذا عطس حمد الله: «الحمد لله»، فيشمته السامع: «يرحمك الله»، فيرد: «يهديكم الله ويصلح بالكم». وكظم التثاؤب بقدر الاستطاعة.',
        'Say Alhamdulillah after sneezing; reply YarhamukAllah; return YahdikumAllah.',
        'صحيح البخاري (٦٢٢٤)',
      ),
      (
        'آداب الطريق والأماكن العامة',
        'Public Spaces & Road Etiquette',
        'غض البصر، كف الأذى، رد السلام، الأمر بالمعروف، عدم الإسراف في الماء والطعام، والرفق بكبار السن والحيوان.',
        'Lower the gaze, prevent harm, return Salam, do not waste water or food, care for elderly & animals.',
        'متفق عليه: البخاري (٢٤٦٥) ومسلم (٢١٢١)',
      ),
    ];

/// Social & Family occasion Duas (Travel, Breaking fast, Newlywed, Newborn, Condolence, Sick visit).
const socialOccasionDuas =
    <(String titleAr, String titleEn, String ar, String en, String src)>[
      (
        'دعاء السفر والركوب',
        'Travel & Vehicle Du’a',
        '«اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَٰذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَىٰ رَبِّنَا لَمُنقَلِبُونَ... اللَّهُمَّ هَوِّنْ عَلَيْنَا سَفَرَنَا هَذَا»',
        '“Glory be to Him who subjected this for us... O Allah, grant us righteousness and ease our journey.”',
        'صحيح مسلم (١٣٤٢)',
      ),
      (
        'دعاء الإفطار عند الصيام',
        'Breaking the Fast (Iftar)',
        '«ذَهَبَ الظَّمَأُ، وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ»',
        '“The thirst is gone, the veins are moistened, and the reward is confirmed, if Allah wills.”',
        'أبو داود (٢٣٥٧)، الأعظمي: حسن',
      ),
      (
        'التهنئة بالزواج وعقد النكاح',
        'Congratulating the Newlywed',
        '«بَارَكَ اللَّهُ لَكَ، وَبَارَكَ عَلَيْكَ، وَجَمَعَ بَيْنَكُمَا فِي خَيْرٍ»',
        '“May Allah bless you, shower His blessings upon you, and unite you both in goodness.”',
        'أبو داود (٢١٣٠)، الأعظمي: حسن',
      ),
      (
        'عيادة المريض والدعاء له',
        'Visiting the Sick',
        '«لَا بَأْسَ، طَهُورٌ إِنْ شَاءَ اللَّهُ» · «أَسْأَلُ اللَّهَ الْعَظِيمَ رَبَّ الْعَرْشِ الْعَظِيمِ أَنْ يَشْفِيَكَ» (٧ مرات)',
        '“No harm; purification, insha’Allah.” And ask Allah 7 times to heal them.',
        'البخاري (٣٦١٦)، الترمذي (٢٠٨٣)',
      ),
      (
        'التعزية عند المصيبة',
        'Comforting the Bereaved',
        '«إِنَّ لِلَّهِ مَا أَخَذَ، وَلَهُ مَا أَعْطَى، وَكُلُّ شَيْءٍ عِنْدَهُ بِأَجَلٍ مُسَمًّى، فَلْتَصْبِرْ وَلْتَحْتَسِبْ»',
        '“Indeed, to Allah belongs what He took and what He gave; everything with Him has an appointed term, so be patient and seek reward.”',
        'متفق عليه: البخاري (١٢٨٤) ومسلم (٩٢٣)',
      ),
    ];
