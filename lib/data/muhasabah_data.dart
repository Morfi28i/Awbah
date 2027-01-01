import 'l10n.dart';

/// The five prayers of the first step. Each takes the place it was prayed in
/// (T-108), or «after its time» / «missed».
const muhasabahFard = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// Where a prayer was prayed, as the owner listed them (T-108).
const muhasabahPlaces = ['takbirah', 'jamaah', 'alone', 'home'];

/// Not asked about while prayer isn't due (menstruation, postnatal bleeding).
const muhasabahPrayers = [...muhasabahFard, 'khushu', 'rawatib', 'witr'];

String muhasabahPrayerName(String id) => switch (id) {
  'fajr' => L10n.tr('الفجر', 'Fajr'),
  'dhuhr' => L10n.tr('الظهر', 'Dhuhr'),
  'asr' => L10n.tr('العصر', 'Asr'),
  'maghrib' => L10n.tr('المغرب', 'Maghrib'),
  _ => L10n.tr('العشاء', 'Isha'),
};

String muhasabahPlaceName(String place) => switch (place) {
  'takbirah' => L10n.tr('تكبيرة الإحرام', 'From the first takbir'),
  'jamaah' => L10n.tr('لحقت الجماعة', 'Joined the jama’ah'),
  'alone' => L10n.tr('المسجد لوحدي', 'Mosque, on my own'),
  'home' => L10n.tr('في البيت', 'At home'),
  _ => L10n.tr('اتصلّت', 'Prayed'),
};

/// T-108: the second step, a short list to tick instead of a question with two
/// answers each (T-89 had thirty of them). The names are nouns so the same
/// words serve as tomorrow's goal.
List<(String title, List<(String id, String text)> items)> get muhasabahDay => [
  (
    L10n.tr('عبادتي', 'My worship'),
    [
      ('rawatib', L10n.tr('السنن الرواتب', 'Sunnah Rawatib')),
      ('witr', L10n.tr('الوتر', 'Witr')),
      ('wird', L10n.tr('ورد القرآن', 'Qur’an portion')),
      ('khushu', L10n.tr('الخشوع في الصلاة', 'Presence in prayer')),
      ('morning', L10n.tr('أذكار الصباح', 'Morning Adhkar')),
      ('evening', L10n.tr('أذكار المساء', 'Evening Adhkar')),
    ],
  ),
  (
    L10n.tr('نفسي والناس', 'Myself and others'),
    [
      ('gheebah', L10n.tr('حفظ اللسان', 'Guarding my tongue')),
      ('gaze', L10n.tr('غضّ البصر', 'Lowering my gaze')),
      ('parents', L10n.tr('برّ الأهل', 'Kindness to family')),
      ('rights', L10n.tr('ما ظلمتش حد', 'Wronging no one')),
      ('help', L10n.tr('صدقة أو مساعدة', 'Charity or help')),
      ('istighfar', L10n.tr('الاستغفار', 'Asking forgiveness')),
    ],
  ),
];
