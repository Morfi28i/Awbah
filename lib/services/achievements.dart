import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import 'haptics.dart';

/// Category of recorded worship act in the user's chronological activity log.
enum ActivityKind { prayer, adhkar, tasbih, khatma }

/// Single completed act stored in the local worship log (also synced by LocalBackup).
class ActivityEntry {
  const ActivityEntry({
    required this.kind,
    required this.titleAr,
    required this.titleEn,
    required this.detailAr,
    required this.detailEn,
    required this.atMs,
    this.tier = 1,
  });

  final ActivityKind kind;
  final String titleAr;
  final String titleEn;
  final String detailAr;
  final String detailEn;
  final int atMs;
  final int tier;

  String get title => L10n.tr(titleAr, titleEn);
  String get detail => L10n.tr(detailAr, detailEn);
  DateTime get at => DateTime.fromMillisecondsSinceEpoch(atMs);

  Map<String, dynamic> toJson() => {
    'k': kind.name,
    'ta': titleAr,
    'te': titleEn,
    'da': detailAr,
    'de': detailEn,
    'at': atMs,
    't': tier,
  };

  static ActivityEntry? fromJson(Map<String, dynamic> j) {
    final kindName = j['k'] as String?;
    final kind = ActivityKind.values
        .where((e) => e.name == kindName)
        .firstOrNull;
    if (kind == null) return null;
    return ActivityEntry(
      kind: kind,
      titleAr: (j['ta'] as String?) ?? '',
      titleEn: (j['te'] as String?) ?? '',
      detailAr: (j['da'] as String?) ?? '',
      detailEn: (j['de'] as String?) ?? '',
      atMs: (j['at'] as num?)?.toInt() ?? 0,
      tier: ((j['t'] as num?)?.toInt() ?? 1).clamp(1, 4),
    );
  }
}

/// Dynamic encouragement / congratulation card whose intensity & messaging scale across tiers 1..4.
class AchievementBanner {
  const AchievementBanner({
    required this.id,
    required this.tier,
    required this.tierBadgeAr,
    required this.tierBadgeEn,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    this.proofAr,
    this.proofEn,
    this.rateLabelAr,
    this.rateLabelEn,
  });

  final String id;
  final int
  tier; // 1 = warm toast, 2 = crest glow, 3 = radiant burst, 4 = royal mihrab
  final String tierBadgeAr;
  final String tierBadgeEn;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String? proofAr;
  final String? proofEn;
  final String? rateLabelAr;
  final String? rateLabelEn;

  String get badge => L10n.tr(tierBadgeAr, tierBadgeEn);
  String get title => L10n.tr(titleAr, titleEn);
  String get subtitle => L10n.tr(subtitleAr, subtitleEn);
  String? get proof => proofAr == null ? null : L10n.tr(proofAr!, proofEn!);
  String? get rateLabel =>
      rateLabelAr == null ? null : L10n.tr(rateLabelAr!, rateLabelEn!);
}

/// Tracks chronological worship activity & issues progressively grander celebrations as rates grow.
class Achievements extends ChangeNotifier {
  Achievements._();
  static final Achievements I = Achievements._();

  static const _logKey = 'sakina.f.activity.v1';
  static const _milestoneKey = 'sakina.f.milestones.v1';
  static const int _maxEntries = 200;

  SharedPreferences? _sp;
  bool _loaded = false;
  final List<ActivityEntry> _entries = [];
  final Set<String> _milestones = {};
  final Queue<AchievementBanner> _queue = Queue<AchievementBanner>();

  List<ActivityEntry> get entries => List.unmodifiable(_entries);
  Set<String> get milestones => Set.unmodifiable(_milestones);
  AchievementBanner? get currentBanner => _queue.isEmpty ? null : _queue.first;

  /// Current momentum tier (`1..4`) calculated from streak, total prayers, adhkar rate, & tasbih.
  int get momentumTier {
    final s = Settings.I;
    final score =
        s.streak * 12 +
        s.totalPrayed +
        (s.tasbihTotal ~/ 20) +
        (_milestones.length * 15);
    if (s.streak >= 30 || s.totalPrayed >= 500 || score >= 600) return 4;
    if (s.streak >= 7 || s.totalPrayed >= 100 || score >= 160) return 3;
    if (s.streak >= 3 || s.totalPrayed >= 25 || score >= 45) return 2;
    return 1;
  }

  String get rankTitle => switch (momentumTier) {
    4 => L10n.tr('تاج المداومة · همّة عالية', 'Crown of Steadfastness · Peak'),
    3 => L10n.tr('إقبال ومواظبة · مستوى متقدّم', 'Constant Devotion · Level 3'),
    2 => L10n.tr('ثبات جميل · معدّل متصاعد', 'Growing Rhythm · Level 2'),
    _ => L10n.tr('بداية مباركة · في الطريق', 'Blessed Start · Level 1'),
  };

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    _sp = await SharedPreferences.getInstance();
    _readFromPrefs();
  }

  void _readFromPrefs() {
    final sp = _sp;
    if (sp == null) return;
    _entries.clear();
    final raw = sp.getString(_logKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final entry = ActivityEntry.fromJson(
                Map<String, dynamic>.from(item),
              );
              if (entry != null) _entries.add(entry);
            }
          }
        }
      } catch (_) {}
    }
    _milestones
      ..clear()
      ..addAll(sp.getStringList(_milestoneKey) ?? const []);
  }

  /// Called after LocalBackup restores SharedPreferences.
  Future<void> reload() async {
    _sp ??= await SharedPreferences.getInstance();
    await _sp!.reload();
    _readFromPrefs();
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final sp = _sp ??= await SharedPreferences.getInstance();
    await sp.setString(
      _logKey,
      jsonEncode([for (final e in _entries) e.toJson()]),
    );
    await sp.setStringList(_milestoneKey, _milestones.toList());
  }

  void _pushEntry(ActivityEntry entry) {
    _entries.insert(0, entry);
    if (_entries.length > _maxEntries) {
      _entries.removeRange(_maxEntries, _entries.length);
    }
  }

  void dismissBanner() {
    if (_queue.isEmpty) return;
    _queue.removeFirst();
    notifyListeners();
  }

  /// T-108: screens that mark several deeds at once (the nightly reflection)
  /// keep the log and hold the banners while they are open.
  static int quiet = 0;

  void _enqueue(AchievementBanner b) {
    if (quiet > 0) return;
    if (_queue.any((q) => q.id == b.id)) return;
    _queue.add(b);
    if (b.tier >= 3) {
      Haptics.heavyImpact();
    } else if (b.tier == 2) {
      Haptics.mediumImpact();
    } else {
      Haptics.selectionClick();
    }
    notifyListeners();
  }

  static const _prayerNamesAr = {
    'fajr': 'الفجر',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  static const _prayerNamesEn = {
    'fajr': 'Fajr',
    'dhuhr': 'Dhuhr',
    'asr': 'Asr',
    'maghrib': 'Maghrib',
    'isha': 'Isha',
  };

  /// T-60: (day, prayer) for every prayer logged in the feed, to rebuild the per-day log once.
  Iterable<(String, String)> prayerMarks() sync* {
    for (final e in _entries) {
      if (e.kind != ActivityKind.prayer) continue;
      final id = _prayerNamesEn.entries
          .where((n) => e.titleEn == '${n.value} Prayer')
          .map((n) => n.key)
          .firstOrNull;
      if (id == null) continue;
      yield (Settings.dayKey(DateTime.fromMillisecondsSinceEpoch(e.atMs)), id);
    }
  }

  Future<void> recordPrayer(String prayerId, {required bool done}) async {
    await ensureLoaded();
    if (!done) return;

    final s = Settings.I;
    final pAr = _prayerNamesAr[prayerId] ?? prayerId;
    final pEn = _prayerNamesEn[prayerId] ?? prayerId;
    final doneToday = s.prayedToday.values.where((v) => v).length;
    final curTier = momentumTier;

    _pushEntry(
      ActivityEntry(
        kind: ActivityKind.prayer,
        titleAr: 'صلاة $pAr',
        titleEn: '$pEn Prayer',
        detailAr: 'تمّت صلاة اليوم · المجموع ${s.totalPrayed}',
        detailEn: 'Logged today · Total ${s.totalPrayed}',
        atMs: DateTime.now().millisecondsSinceEpoch,
        tier: doneToday >= 5 ? (curTier < 2 ? 2 : curTier) : curTier,
      ),
    );

    AchievementBanner? milestoneBanner;

    // 1. Check streak escalations (3 / 7 / 14 / 30 / 100 days).
    final streakTargets =
        <int, (int tier, String ar, String en, String proofAr, String proofEn)>{
          100: (
            4,
            'مائة يوم على الصلوات الخمس!',
            '100 straight days of all five!',
            '«أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ» · متفق عليه',
            '“The deeds most beloved to Allah are the most consistent.” · Bukhari & Muslim',
          ),
          30: (
            4,
            'شهر كامل بدون انقطاع!',
            'An entire unbroken month!',
            '«أَرَأَيْتُمْ لَوْ أَنَّ نَهْرًا بِبَابِ أَحَدِكُمْ يَغْتَسِلُ فِيهِ كُلَّ يَوْمٍ خَمْسَ مَرَّاتٍ» · متفق عليه',
            '“Like a river at your door in which one bathes five times daily.” · Bukhari & Muslim',
          ),
          14: (
            3,
            'أسبوعان من المواظبة!',
            'Two full weeks steadfast!',
            '«حَافِظُوا عَلَى الصَّلَوَاتِ وَالصَّلَاةِ الْوُسْطَىٰ» · البقرة: ٢٣٨',
            '“Guard strictly the prayers and the middle prayer.” · Al-Baqarah 238',
          ),
          7: (
            3,
            'أسبوع كامل على الفرائض الخمس!',
            'Full week of all five daily prayers!',
            '«الصَّلَوَاتُ الْخَمْسُ ... كَفَّارَةٌ لِمَا بَيْنَهُنَّ» · صحيح مسلم',
            '“The five daily prayers expiate sins committed between them.” · Sahih Muslim',
          ),
          3: (
            2,
            '٣ أيام متواصلة بالخمس!',
            '3 consecutive days of five prayers!',
            'بارك الله في ثباتك وزادك إقبالاً',
            'May Allah bless your consistency and increase your resolve.',
          ),
        };

    for (final entry in streakTargets.entries) {
      if (s.streak >= entry.key && _milestones.add('streak_${entry.key}')) {
        final v = entry.value;
        milestoneBanner = AchievementBanner(
          id: 'streak_${entry.key}',
          tier: v.$1,
          tierBadgeAr: 'إنجاز مداومة · درجة ${v.$1}',
          tierBadgeEn: 'Consistency Milestone · Tier ${v.$1}',
          titleAr: v.$2,
          titleEn: v.$3,
          subtitleAr: 'سلسلتك وصلت ${s.streak} أيام ورا بعض بالصلوات الخمس',
          subtitleEn: 'You reached a ${s.streak}-day five-prayer streak',
          proofAr: v.$4,
          proofEn: v.$5,
          rateLabelAr: '${s.streak} يوم متواصل',
          rateLabelEn: '${s.streak}-day streak',
        );
        break;
      }
    }

    // 2. Check cumulative prayer count milestones (10 / 50 / 100 / 500 / 1000).
    if (milestoneBanner == null) {
      final countTargets = <int, int>{1000: 4, 500: 4, 100: 3, 50: 3, 10: 2};
      for (final e in countTargets.entries) {
        if (s.totalPrayed >= e.key && _milestones.add('prayers_${e.key}')) {
          milestoneBanner = AchievementBanner(
            id: 'prayers_${e.key}',
            tier: e.value,
            tierBadgeAr: 'رصيد صلوات · درجة ${e.value}',
            tierBadgeEn: 'Prayer Count · Tier ${e.value}',
            titleAr: 'بلغت ${e.key} صلاة مسجّلة!',
            titleEn: 'Reached ${e.key} logged prayers!',
            subtitleAr: 'كل خطوة وسجدة في ميزان حسناتك إن شاء الله',
            subtitleEn: 'Every prayer logged builds lasting light, insha’Allah',
            proofAr: '«مَا مِنْ مُسْلِمٍ يَتَطَهَّرُ فَيُتِمُّ الطُّهُورَ ... فَيَمْشِي إِلَى الصَّلَاةِ إِلَّا رُفِعَ دَرَجَةً»',
            proofEn: '“Each step taken toward prayer raises a degree and erases a sin.”',
            rateLabelAr: '${s.totalPrayed} صلاة',
            rateLabelEn: '${s.totalPrayed} prayers',
          );
          break;
        }
      }
    }

    // 3. Daily 5/5 full day completion (tier scales with current momentumTier, min tier 2).
    if (milestoneBanner == null && doneToday == 5) {
      final dayId = 'all5_${Settings.dayKey()}';
      if (_milestones.add(dayId)) {
        final t = curTier < 2 ? 2 : curTier;
        milestoneBanner = AchievementBanner(
          id: dayId,
          tier: t,
          tierBadgeAr: 'اكتملت الخمس اليوم · درجة $t',
          tierBadgeEn: 'All 5 Today · Tier $t',
          titleAr: 'تمّت صلوات اليوم الخمس بحمد الله',
          titleEn: 'All five prayers completed today!',
          subtitleAr: s.streak >= 2
              ? 'معدّلك في تصاعد: ${s.streak} أيام متواصلة'
              : 'يوم مكتمل بالطاعة والسكينة',
          subtitleEn: s.streak >= 2
              ? 'Rising streak: ${s.streak} days in a row'
              : 'A full day anchored in prayer',
          rateLabelAr: '٥ / ٥ اليوم',
          rateLabelEn: '5 / 5 today',
        );
      }
    }

    // 4. Individual prayer encouragement at current rate tier (1..3 gentle ping).
    milestoneBanner ??= AchievementBanner(
      id: 'pray_${prayerId}_${Settings.dayKey()}',
      tier: 1,
      tierBadgeAr: 'طاعة مسجّلة',
      tierBadgeEn: 'Logged',
      titleAr: 'تقبّل الله صلاة $pAr',
      titleEn: 'May Allah accept $pEn',
      subtitleAr: doneToday >= 3
          ? 'أدّيت $doneToday من ٥ صلوات اليوم — استمر'
          : 'ثبّتك الله وتقبّل منك',
      subtitleEn: doneToday >= 3
          ? '$doneToday of 5 prayers done today — keep going'
          : 'Keep your heart anchored at every prayer',
    );

    _enqueue(milestoneBanner);
    await _persist();
    notifyListeners();
  }

  Future<void> recordAdhkar(String key, String labelAr, String labelEn) async {
    await ensureLoaded();
    final s = Settings.I;
    final bothToday = s.adhkarRead('morning') && s.adhkarRead('evening');
    final tier = bothToday ? (momentumTier < 2 ? 2 : momentumTier) : 1;

    _pushEntry(
      ActivityEntry(
        kind: ActivityKind.adhkar,
        titleAr: labelAr,
        titleEn: labelEn,
        detailAr: bothToday
            ? 'أتممت أذكار الصباح والمساء اليوم'
            : 'حصنٌ وذكرٌ محفوظ في سجلّك',
        detailEn: bothToday
            ? 'Morning & evening adhkar both complete today'
            : 'Recorded in your worship log',
        atMs: DateTime.now().millisecondsSinceEpoch,
        tier: tier,
      ),
    );

    AchievementBanner banner;
    final bothKey = 'adhkar_both_${Settings.dayKey()}';
    if (bothToday && _milestones.add(bothKey)) {
      final bothCount = _entries
          .where((e) => e.kind == ActivityKind.adhkar)
          .length;
      final t = bothCount >= 14 ? 3 : 2;
      banner = AchievementBanner(
        id: bothKey,
        tier: t,
        tierBadgeAr: 'حصن اليوم الكامل · درجة $t',
        tierBadgeEn: 'Full Daily Shield · Tier $t',
        titleAr: 'أتممت أذكار الصباح والمساء!',
        titleEn: 'Morning & Evening Adhkar complete!',
        subtitleAr: 'حفظك الله برعايته وأدام ذكرك له',
        subtitleEn: 'Protected morning and night in remembrance of Allah',
        proofAr: '﴿وَاذْكُر رَّبَّكَ فِي نَفْسِكَ تَضَرُّعًا وَخِيفَةً ... بِالْغُدُوِّ وَالْآصَالِ﴾ · الأعراف: ٢٠٥',
        proofEn: '“Remember your Lord within yourself in humility morning and evening.” · Al-A’raf 205',
      );
    } else {
      banner = AchievementBanner(
        id: 'dhikr_${key}_${Settings.dayKey()}',
        tier: 1,
        tierBadgeAr: 'ذكر مبارك',
        tierBadgeEn: 'Adhkar Complete',
        titleAr: 'تقبّل الله $labelAr',
        titleEn: 'May Allah accept $labelEn',
        subtitleAr: 'ألا بذكر الله تطمئن القلوب',
        subtitleEn: 'Verily, in the remembrance of Allah do hearts find rest',
      );
    }

    _enqueue(banner);
    await _persist();
    notifyListeners();
  }

  Future<void> recordTasbih(int totalCount, {String? phraseAr}) async {
    await ensureLoaded();
    if (totalCount <= 0) return;

    // Celebrates meaningful round totals (33, 100, 300, 500, 1000, 2000, ...)
    const thresholds = [10000, 5000, 2000, 1000, 500, 300, 100, 33];
    int? hit;
    for (final t in thresholds) {
      if (totalCount == t ||
          (totalCount >= t && _milestones.add('tasbih_$t'))) {
        if (totalCount >= t) {
          hit = t;
          break;
        }
      }
    }
    if (hit == null && totalCount % 100 != 0) return;
    final milestone = hit ?? totalCount;
    final tier = milestone >= 1000
        ? 4
        : milestone >= 300
        ? 3
        : milestone >= 100
        ? 2
        : 1;

    _pushEntry(
      ActivityEntry(
        kind: ActivityKind.tasbih,
        titleAr: 'بلغت $milestone تسبيحة',
        titleEn: 'Reached $milestone tasbih',
        detailAr: phraseAr ?? 'رصيد المسبحة مستمر',
        detailEn: 'Tasbih milestone logged',
        atMs: DateTime.now().millisecondsSinceEpoch,
        tier: tier,
      ),
    );

    _enqueue(
      AchievementBanner(
        id: 'tasbih_pop_${milestone}_${DateTime.now().millisecondsSinceEpoch ~/ 60000}',
        tier: tier,
        tierBadgeAr: 'ورد تسبيح · درجة $tier',
        tierBadgeEn: 'Tasbih Milestone · Tier $tier',
        titleAr: 'ما شاء الله! $milestone تسبيحة',
        titleEn: 'Masha’Allah! $milestone tasbih',
        subtitleAr: tier >= 3
            ? 'لسانٌ رطب بذكر الله وهمّة عالية'
            : 'سبّح بحمد ربك وزِد في ميزانك',
        subtitleEn: tier >= 3
            ? 'Your tongue stays moist with remembrance of Allah!'
            : 'Every tasbih is a treasure planted in Paradise',
        proofAr: tier >= 2
            ? '«كَلِمَتَانِ خَفِيفَتَانِ عَلَى اللِّسَانِ ثَقِيلَتَانِ فِي الْمِيزَانِ: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ»'
            : null,
        proofEn: tier >= 2
            ? '“Two words light on the tongue, heavy on the Scale: SubhanAllahi wa bihamdihi, SubhanAllahil-Azim.”'
            : null,
        rateLabelAr: '$totalCount إجمالي',
        rateLabelEn: '$totalCount total',
      ),
    );

    await _persist();
    notifyListeners();
  }

  Future<void> recordKhatma(int completedCount, {int daysTaken = 1}) async {
    await ensureLoaded();
    _pushEntry(
      ActivityEntry(
        kind: ActivityKind.khatma,
        titleAr: 'ختمة القرآن الكريم (#$completedCount)',
        titleEn: 'Qur’an Khatma Completed (#$completedCount)',
        detailAr: 'أُتمّت في $daysTaken يوماً · بارك الله لك',
        detailEn: 'Finished in $daysTaken days · BarakAllahu feek',
        atMs: DateTime.now().millisecondsSinceEpoch,
        tier: 4,
      ),
    );
    _milestones.add('khatma_$completedCount');

    _enqueue(
      AchievementBanner(
        id: 'khatma_$completedCount',
        tier: 4,
        tierBadgeAr: 'تاج الختمة · أعلى درجة',
        tierBadgeEn: 'Qur’an Khatma · Peak Honour',
        titleAr: 'هنيئاً لك ختم القرآن الكريم!',
        titleEn: 'Congratulations on completing the Qur’an!',
        subtitleAr:
            'الختمة رقم $completedCount — اللهم اجعله ربيع قلوبنا ونور صدورنا',
        subtitleEn:
            'Khatma #$completedCount — May Allah make the Qur’an your heart’s light',
        proofAr: '«اقْرَءُوا الْقُرْآنَ فَإِنَّهُ يَأْتِي يَوْمَ الْقِيَامَةِ شَفِيعًا لِأَصْحَابِهِ» · صحيح مسلم',
        proofEn: '“Recite the Qur’an, for it will come as an intercessor for its companions.” · Sahih Muslim',
        rateLabelAr: '$completedCount ختمة',
        rateLabelEn: '$completedCount Khatma(s)',
      ),
    );

    await _persist();
    notifyListeners();
  }
}
