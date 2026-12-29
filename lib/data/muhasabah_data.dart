import 'l10n.dart';

/// T-89: one part of the day to look back on, with a question for each thing in
/// it. [icon] is an [Ico] name.
typedef MuhasabahSection = ({
  String id,
  String icon,
  String title,
  List<(String id, String text)> items,
});

/// The five prayers take «on time / late / missed»; everything else yes / short.
const muhasabahFard = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// Every question of the night, part by part, in the app's language.
List<MuhasabahSection> get muhasabahSections => [
  (
    id: 'prayer',
    icon: 'mihrab',
    title: L10n.tr('الصلاة', 'Prayer'),
    items: [
      ('fajr', L10n.tr('الفجر', 'Fajr')),
      ('dhuhr', L10n.tr('الظهر', 'Dhuhr')),
      ('asr', L10n.tr('العصر', 'Asr')),
      ('maghrib', L10n.tr('المغرب', 'Maghrib')),
      ('isha', L10n.tr('العشاء', 'Isha')),
      (
        'khushu',
        L10n.tr(
          'خشعت في صلاتي وما استعجلتش؟',
          'Prayed with presence, without rushing?',
        ),
      ),
      (
        'rawatib',
        L10n.tr('صلّيت السنن الرواتب؟', 'Prayed the Sunnah Rawatib?'),
      ),
      (
        'witr',
        L10n.tr(
          'صلّيت الوتر، أو هصلّيه قبل ما أنام؟',
          'Prayed Witr, or will pray it before sleeping?',
        ),
      ),
    ],
  ),
  (
    id: 'quran',
    icon: 'quran',
    title: L10n.tr('القرآن', 'Qur’an'),
    items: [
      (
        'wird',
        L10n.tr('قرأت وردي من القرآن؟', 'Read my portion of the Qur’an?'),
      ),
      (
        'tadabbur',
        L10n.tr(
          'وقفت عند آية وفكّرت في معناها؟',
          'Paused at an ayah and thought about its meaning?',
        ),
      ),
      (
        'act',
        L10n.tr('عملت بحاجة اتعلمتها منه؟', 'Acted on something it taught me?'),
      ),
    ],
  ),
  (
    id: 'adhkar',
    icon: 'beads',
    title: L10n.tr('الأذكار', 'Adhkar'),
    items: [
      ('morning', L10n.tr('قلت أذكار الصباح؟', 'Said the morning adhkar?')),
      ('evening', L10n.tr('قلت أذكار المساء؟', 'Said the evening adhkar?')),
      (
        'after_prayer',
        L10n.tr(
          'قلت الأذكار بعد كل صلاة؟',
          'Said the adhkar after each prayer?',
        ),
      ),
      (
        'salawat',
        L10n.tr('صلّيت على النبي ﷺ؟', 'Sent salawat upon the Prophet ﷺ?'),
      ),
    ],
  ),
  (
    id: 'self',
    icon: 'heart',
    title: L10n.tr('اللسان والقلب', 'Tongue and heart'),
    items: [
      (
        'gheebah',
        L10n.tr(
          'حفظت لساني من الغيبة والنميمة؟',
          'Kept my tongue from backbiting and gossip?',
        ),
      ),
      (
        'sidq',
        L10n.tr('صدقت في كلامي ووعودي؟', 'Was true to my words and promises?'),
      ),
      ('gaze', L10n.tr('غضّيت بصري؟', 'Lowered my gaze?')),
      (
        'anger',
        L10n.tr('مسكت نفسي وقت الغضب؟', 'Held myself back when angry?'),
      ),
      (
        'envy',
        L10n.tr(
          'قلبي خالي من الحسد والكِبر؟',
          'Is my heart free of envy and pride?',
        ),
      ),
    ],
  ),
  (
    id: 'people',
    icon: 'user',
    title: L10n.tr('الناس', 'People'),
    items: [
      (
        'parents',
        L10n.tr(
          'برّيت والديّ، أو دعيت لهم؟',
          'Was good to my parents, or prayed for them?',
        ),
      ),
      ('home', L10n.tr('أحسنت لأهل بيتي؟', 'Was kind to the people at home?')),
      (
        'rights',
        L10n.tr(
          'ما ظلمتش حد، وأدّيت الحقوق لأصحابها؟',
          'Wronged no one, and gave people their rights?',
        ),
      ),
      (
        'help',
        L10n.tr(
          'ساعدت حد أو اتصدّقت، ولو بكلمة طيبة؟',
          'Helped someone or gave charity, even a kind word?',
        ),
      ),
    ],
  ),
  (
    id: 'time',
    icon: 'alarm',
    title: L10n.tr('الوقت والشغل', 'Time and work'),
    items: [
      (
        'time',
        L10n.tr(
          'وقتي راح في اللي ينفعني؟',
          'Spent my time on what benefits me?',
        ),
      ),
      (
        'phone',
        L10n.tr(
          'الموبايل ما أخدش مني أكتر من حقه؟',
          'Kept my phone from taking more than its share?',
        ),
      ),
      (
        'work',
        L10n.tr('أتقنت شغلي أو مذاكرتي؟', 'Did my work or studies well?'),
      ),
    ],
  ),
  (
    id: 'tawbah',
    icon: 'hands',
    title: L10n.tr('التوبة والشكر', 'Repentance and thanks'),
    items: [
      (
        'istighfar',
        L10n.tr('استغفرت ربنا من تقصيري؟', 'Asked Allah’s forgiveness?'),
      ),
      (
        'shukr',
        L10n.tr(
          'شكرت ربنا على نعمة بعينها؟',
          'Thanked Allah for one particular blessing?',
        ),
      ),
      (
        'tomorrow',
        L10n.tr(
          'نويت حاجة واحدة أحسّنها بكرة؟',
          'Chose one thing to do better tomorrow?',
        ),
      ),
    ],
  ),
];
