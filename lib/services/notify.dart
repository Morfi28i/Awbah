import 'package:flutter/foundation.dart'
    show ValueNotifier, kIsWeb, visibleForTesting;

import '../data/days.dart';
import 'web_notify.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Directory, File;
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/hisn_takhrij.dart';
import '../data/adhkar_meanings.dart';
import '../data/native_text.dart';
import '../data/astro.dart';
import '../data/hisn_more.dart';
import '../data/l10n.dart';
import '../data/adhkar.dart';
import '../data/prayer.dart';
import '../data/quran.dart';
import '../data/settings.dart';
import '../data/short_adhkar.dart';
import '../widgets/duration_picker.dart';
import '../widgets/side_dhikr_overlay.dart';
import 'audio.dart';
import 'auto_backup.dart';
import 'day_log.dart';
import 'local_backup.dart';
import 'muhasabah.dart';
import 'planner.dart';
import 'khushoo.dart';
import 'os.dart';
import 'wear.dart';
import 'release_notes.dart';
import '../palette.dart';

/// Buttons pressed on a notification (phone or watch) while the app isn't running are handled in
/// a background isolate. It can't touch the app's settings safely, so it drops a note in this inbox
/// and the app applies it on its next start or resume. The watch app's Kotlin side writes here too.
enum DeliveryIssueKind {
  notifications,
  exactAlarm,
  battery,
  floatingOverlay,
  webNotifications,

  /// T-103: the weekly backup lost its folder, or (web) its week has come.
  backup,
}

/// One actionable delivery/permission blocker surfaced on TodayScreen with a 1-tap fix button.
class DeliveryIssue {
  const DeliveryIssue({
    required this.kind,
    required this.title,
    required this.detail,
    required this.fixLabel,
  });

  final DeliveryIssueKind kind;
  final String title;
  final String detail;
  final String fixLabel;
}

class Inbox {
  static const _key = 'sakina.inbox';
  static const _wear = 'sakina.inbox.wear';
  static const _native =
      'sakina.inbox.native'; // adhan notification buttons (AdhanService.kt)

  static Future<void> add(String action, String? payload) async {
    final sp = await SharedPreferences.getInstance();
    await sp.reload();
    final list = _read(sp.getString(_key));
    list.add({
      'a': action,
      'p': payload ?? '',
      't': DateTime.now().millisecondsSinceEpoch,
    });
    await sp.setString(_key, jsonEncode(list));
  }

  static List<Map<String, dynamic>> _read(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          Map<String, dynamic>.from(e as Map),
      ];
    } catch (_) {
      return [];
    }
  }

  static const _channel = MethodChannel('awbah/wear');

  /// The widgets' and notifications' notes, read and cleared in one step: a tap
  /// that lands in between is never wiped with the ones already read.
  static Future<String?> _takeNative(SharedPreferences sp) async {
    if (OS.android) {
      try {
        return await _channel.invokeMethod<String>('takeInbox');
      } on MissingPluginException catch (_) {
      } on PlatformException catch (_) {}
    }
    final raw = sp.getString(_native);
    if (raw != null) await sp.remove(_native);
    return raw;
  }

  /// Applies pending notes (main isolate only). Returns true if anything changed.
  /// One at a time: two at once would count the same tasbih twice.
  static Future<bool> drain() {
    final run = _last.then((_) => _drain());
    _last = run.catchError((_) => false);
    return run;
  }

  static Future<bool> _last = Future.value(false);

  static Future<bool> _drain() async {
    final sp = await SharedPreferences.getInstance();
    await sp.reload();
    final items = [
      ..._read(sp.getString(_key)),
      ..._read(sp.getString(_wear)),
      ..._read(await _takeNative(sp)),
    ];
    if (items.isEmpty) return false;
    await sp.remove(_key);
    await sp.remove(_wear);
    var changed = false;
    for (final e in items) {
      changed =
          apply(
            e['a'] as String? ?? '',
            e['p'] as String? ?? '',
            DateTime.fromMillisecondsSinceEpoch((e['t'] as num?)?.toInt() ?? 0),
          ) ||
          changed;
    }
    return changed;
  }

  /// One action: 'prayed' with payload 'adhan:fajr' (or just 'fajr'), 'read_morning', 'read_evening'.
  static bool apply(String action, String payload, [DateTime? at]) {
    final s = Settings.I..newDay();
    final now = DateTime.now();
    // T-109: a tap counts on the day it was made, even if AWBAH is only opened
    // the next morning. A date that cannot be right is left out.
    final when = at ?? now;
    if (when.isAfter(now.add(const Duration(minutes: 5))) ||
        now.difference(when).inDays > 30) {
      return false;
    }
    final day = Settings.dayKey(when);
    final today = day == Settings.dayKey(now);
    bool mark(String day, String p, bool v) {
      if (!const {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'}.contains(p) ||
          s.prayedOn(day, p) == v) {
        return false;
      }
      day == s.prayedDay
          ? s.markPrayed(p, v, at: at)
          : s.markPrayedOn(day, p, v);
      return true;
    }

    if (action == 'prayed') {
      final p = payload.contains(':') ? payload.split(':').last : payload;
      // «prayed» pressed on the Isha notification after midnight: last night's
      final lastNight =
          p == 'isha' &&
          when.isBefore(
            PrayerEngine.forDate(DateTime(when.year, when.month, when.day))
                .times[Prayer.fajr]!,
          );
      return mark(
        lastNight ? Settings.dayKey(when.plusDays(-1)) : day,
        p,
        true,
      );
    }
    if (action == 'prayed_set') {
      final parts = payload.split(':');
      if (parts.length != 2) return false;
      return mark(day, parts[0], parts[1] == '1');
    }
    if (action == 'tasbih') {
      final delta = int.tryParse(payload) ?? 1;
      if (delta <= 0) return false;
      // yesterday's beads join the total, not today's count
      today ? s.countTasbih(delta) : s.tasbihTotal += delta;
      s.save();
      return true;
    }
    if (action.startsWith('read_')) {
      final w = action.substring(5);
      if (!today) {
        final deed = w == 'morning' ? DayLog.morning : DayLog.evening;
        if (DayLog.I.has(day, deed)) return false;
        unawaited(DayLog.I.set(day, deed, true));
        return true;
      }
      if (s.adhkarRead(w)) return false;
      s.markAdhkar(w);
      return true;
    }
    return false;
  }
}

@pragma('vm:entry-point')
Future<void> notificationBackground(NotificationResponse r) async {
  DartPluginRegistrant.ensureInitialized();
  if (r.actionId != null && r.actionId!.isNotEmpty) {
    await Inbox.add(r.actionId!, r.payload);
  }
}

/// Schedules the adhan, pre-adhan reminders, iqama and adhkar reminders.
/// Adhan alarms use Android's alarm-clock mode: the system never delays them for Doze or battery saving,
/// so they fire on the exact minute. Each sound lives on its own channel (a channel's sound is fixed).
class Notify {
  static final plugin = FlutterLocalNotificationsPlugin();
  static String? launchPayload;
  static void Function(String payload)? onOpen;
  static final resumeTick = ValueNotifier<int>(0);

  static String formatDhikrInterval(int m) => durationLabel(m);

  static Future<void> init() async {
    // The time zone is needed on the web too: without it `tz.local` stays UTC
    // and every prayer time showed hours off in the browser (T-20).
    if (tz.timeZoneDatabase.locations.isEmpty) tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
    if (kIsWeb) return; // no OS alarms / widgets in the browser PWA
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_awbah'),
        // Don't ask on iOS before the UI exists (it blanked the first launch);
        // onboarding asks at the right moment via [requestNotifications].
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        final a = r.actionId;
        if (a != null && a.isNotEmpty) {
          if (Inbox.apply(a, r.payload ?? '')) Wear.sync();
          return;
        }
        if (r.payload != null) onOpen?.call(r.payload!);
      },
      onDidReceiveBackgroundNotificationResponse: notificationBackground,
    );
    await _dropOldChannels();
    await _installIosTones();
    final launch = await plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      launchPayload = launch!.notificationResponse?.payload;
    }
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android => plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static Future<bool> requestNotifications() async {
    if (kIsWeb) return false;
    final ios = plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            sound: true,
            badge: true,
          ) ??
          false;
    }
    return await _android?.requestNotificationsPermission() ?? false;
  }

  static Future<bool> requestExactAlarms() async =>
      await _android?.requestExactAlarmsPermission() ?? false;
  static Future<bool> requestFullScreen() async =>
      await _android?.requestFullScreenIntentPermission() ?? false;
  static Future<bool> requestBattery() async =>
      (await Permission.ignoreBatteryOptimizations.request()).isGranted;
  static Future<bool> requestOverlay() async {
    await AdhanNative.overlayAccess();
    return AdhanNative.canDrawOverlays();
  }

  static Future<bool> batteryOk() async =>
      Permission.ignoreBatteryOptimizations.isGranted;
  static Future<bool> notificationsOk() async {
    if (kIsWeb) return false;
    if (OS.ios) {
      final st = await Permission.notification.status;
      return st.isGranted || st.isProvisional;
    }
    return await _android?.areNotificationsEnabled() ?? false;
  }

  static Future<bool> exactOk() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  /// T-103: the weekly backup needs the user: a folder, or a tap on the web.
  static DeliveryIssue? get _backupIssue {
    final b = AutoBackup.I;
    if (!b.on) return null;
    if (b.lost) {
      return DeliveryIssue(
        kind: DeliveryIssueKind.backup,
        title: L10n.tr(
          'النسخة الأسبوعية واقفة',
          'The weekly backup has stopped',
        ),
        detail: L10n.tr(
          'الفولدر اللي اخترته اتنقل أو اتمسح، أو إذنه اتلغى.',
          'The folder you chose was moved or deleted, or closed to AWBAH.',
        ),
        fixLabel: L10n.tr('اختار فولدر', 'Choose a folder'),
      );
    }
    if (kIsWeb && b.due()) {
      return DeliveryIssue(
        kind: DeliveryIssueKind.backup,
        title: L10n.tr('معاد النسخة الأسبوعية', 'Time for the weekly backup'),
        detail: L10n.tr(
          'المتصفح مابيحفظش ملفات لوحده، فمحتاج لمسة منك.',
          'A browser does not save files by itself, so it takes one tap.',
        ),
        fixLabel: L10n.tr('نزّل النسخة', 'Download'),
      );
    }
    return null;
  }

  /// Checks every platform delivery prerequisite for adhan, notifications, and floating adhkar.
  static Future<List<DeliveryIssue>> diagnoseDelivery() async => [
    ...await _deliveryIssues(),
    ?_backupIssue,
  ];

  static Future<List<DeliveryIssue>> _deliveryIssues() async {
    final s = Settings.I;
    final issues = <DeliveryIssue>[];
    if (kIsWeb) {
      if (WebNotify.supported && WebNotify.permission != 'granted') {
        issues.add(
          DeliveryIssue(
            kind: DeliveryIssueKind.webNotifications,
            title: L10n.tr(
              'إشعارات المتصفح مش مفعّلة',
              'Browser notifications are off',
            ),
            detail: WebNotify.permission == 'denied'
                ? L10n.tr(
                    'المتصفح مانع الإشعارات؛ اسمح بها من أيقونة القفل جنب الرابط.',
                    'Notifications are blocked in browser site settings.',
                  )
                : L10n.tr(
                    'اسمح بالإشعارات عشان الأذان والتذكيرات توصل في وقتها.',
                    'Allow notifications so adhan and reminders arrive on time.',
                  ),
            fixLabel: L10n.tr('فعّل الإشعارات', 'Enable'),
          ),
        );
      }
      return issues;
    }

    if (OS.android) {
      if (!await notificationsOk()) {
        issues.add(
          DeliveryIssue(
            kind: DeliveryIssueKind.notifications,
            title: L10n.tr(
              'إذن الإشعارات مقفول',
              'Notifications permission is off',
            ),
            detail: L10n.tr(
              'من غيره الأذان وتنبيهات الأذكار والصلوات مش هتوصلك.',
              'Without it, adhan alerts and reminders cannot arrive.',
            ),
            fixLabel: L10n.tr('اسمح بالإشعارات', 'Allow'),
          ),
        );
      }
      if (!await exactOk()) {
        issues.add(
          DeliveryIssue(
            kind: DeliveryIssueKind.exactAlarm,
            title: L10n.tr(
              'إذن المنبّهات الدقيقة مقفول',
              'Exact alarms permission is off',
            ),
            detail: L10n.tr(
              'النظام ممكن يأخّر الأذان و«نسمة ذكر» عن وقتها.',
              'Android may delay adhan alarms and floating adhkar.',
            ),
            fixLabel: L10n.tr('فعّل المنبّهات', 'Fix alarm'),
          ),
        );
      }
      if (!await batteryOk()) {
        issues.add(
          DeliveryIssue(
            kind: DeliveryIssueKind.battery,
            title: L10n.tr(
              'توفير البطارية ممكن يوقف أوبة في الخلفية',
              'Battery optimization may stop alerts in background',
            ),
            detail: L10n.tr(
              'استثنِ أوبة من توفير البطارية عشان الأذان والتذكيرات تشتغل دائماً.',
              'Exclude AWBAH from battery restrictions so alerts stay reliable.',
            ),
            fixLabel: L10n.tr('استثنِ أوبة', 'Fix battery'),
          ),
        );
      }
      if (s.dhikrFloat &&
          s.effectiveDhikrEvery > 0 &&
          !await AdhanNative.canDrawOverlays()) {
        issues.add(
          DeliveryIssue(
            kind: DeliveryIssueKind.floatingOverlay,
            title: L10n.tr(
              'الأذكار العائمة محتاجة إذن الظهور فوق التطبيقات',
              'Floating dhikr needs "Display over other apps"',
            ),
            detail: L10n.tr(
              '«نسمة ذكر» متفعّلة بس مش هتظهر برّه التطبيق غير بعد منح الإذن.',
              'Dhikr breeze is enabled, but cannot float over apps until allowed.',
            ),
            fixLabel: L10n.tr('امنح الإذن', 'Grant permission'),
          ),
        );
      }
      return issues;
    }

    if (OS.ios) {
      final st = await Permission.notification.status;
      if (!st.isGranted && !st.isProvisional) {
        issues.add(
          DeliveryIssue(
            kind: DeliveryIssueKind.notifications,
            title: L10n.tr(
              'إذن الإشعارات مقفول على الآيفون',
              'iPhone notifications are turned off',
            ),
            detail: L10n.tr(
              'فعّل الإشعارات عشان الأذان وتنبيهات الأذكار توصل.',
              'Enable notifications so adhan and dhikr reminders arrive.',
            ),
            fixLabel: L10n.tr('فعّل الإشعارات', 'Enable'),
          ),
        );
      }
    }
    return issues;
  }

  /// Attempts the exact 1-tap OS resolution for [kind], falling back to app settings if blocked.
  static Future<void> fixDeliveryIssue(DeliveryIssueKind kind) async {
    switch (kind) {
      case DeliveryIssueKind.notifications:
        final ok = await requestNotifications();
        if (!ok) await openAppSettings();
      case DeliveryIssueKind.exactAlarm:
        final ok = await requestExactAlarms();
        if (!ok) await openAppSettings();
      case DeliveryIssueKind.battery:
        final ok = await requestBattery();
        if (!ok && !await batteryOk()) await openAppSettings();
      case DeliveryIssueKind.floatingOverlay:
        await requestOverlay();
      case DeliveryIssueKind.webNotifications:
        await WebNotify.request();
      case DeliveryIssueKind.backup:
        if (!kIsWeb) {
          await AutoBackup.I.fixFolder();
        } else if (await LocalBackup.I.exportToDevice()) {
          await AutoBackup.I.saved();
        }
        return;
    }
    await rescheduleAll();
  }

  /// Older builds made one channel per sound; the adhan now plays from AdhanService, so remove them.
  static Future<void> _dropOldChannels() async {
    try {
      final chans = await _android?.getNotificationChannels() ?? [];
      for (final c in chans) {
        if (c.id.startsWith('adhan2_') || c.id.startsWith('adhan3_')) {
          await _android?.deleteNotificationChannel(channelId: c.id);
        }
      }
    } catch (_) {}
  }

  /// What AdhanService plays: a bundled raw sound or a file the user added.
  static String soundFor(String voice) {
    for (final v in Settings.I.customVoices) {
      if (v.id == voice) return 'file:${v.path}';
    }
    return 'raw:${voices.any((v) => v.id == voice) ? voice : 'adhan_jazi'}';
  }

  static Map<String, dynamic> adhanItem(
    DateTime when,
    String prayer,
    String title,
    String body,
    String voice,
  ) => {
    't': when.millisecondsSinceEpoch,
    'prayer': prayer,
    'title': title,
    'body': body,
    'sound': soundFor(voice),
    // the native adhan notification shows these on its buttons / channel
    'en': L10n.isEn,
    'stop': L10n.tr('سكّت النداء', 'Silence'),
    'prayed': L10n.tr('صلّيتها ✓', 'Prayed it ✓'),
  };

  static List<Map<String, dynamic>> _adhans = [];

  static const _candle = Color(
    0xFF819595,
  ); // Awbah's Misty Sage-Teal notification accent
  /// T-27.3: the short alerts' sound — the phone's own, or AWBAH's bell /
  /// dawn chime (a channel's sound is fixed, so each has its own channel).
  static String get _toneKey => Settings.I.alertTone;
  static String? get _toneRaw => switch (_toneKey) {
    'bell' => 'awbah_bell',
    'chime' => 'awbah_chime',
    _ => null,
  };
  static String get _toneSuffix => _toneRaw == null ? '' : '_$_toneKey';
  static String get _toneName => switch (_toneKey) {
    'bell' => L10n.tr(' · جرس أوبة', ' · AWBAH bell'),
    'chime' => L10n.tr(' · رنّة الفجر', ' · Dawn chime'),
    _ => '',
  };

  /// iOS plays a custom sound from Library/Sounds ([_installIosTones]).
  static NotificationDetails _details(AndroidNotificationDetails d) {
    final short =
        d.channelId.startsWith('tone') || d.channelId.startsWith('pre_');
    final raw = _toneRaw;
    return NotificationDetails(
      android: d,
      iOS: short && raw != null
          ? DarwinNotificationDetails(sound: '$raw.wav')
          : null,
    );
  }

  static Future<void> _installIosTones() async {
    if (!OS.ios) return;
    try {
      final lib = await getLibraryDirectory();
      final dir = Directory('${lib.path}/Sounds');
      await dir.create(recursive: true);
      for (final n in const ['awbah_bell', 'awbah_chime', 'awbah_salawat']) {
        final f = File('${dir.path}/$n.wav');
        if (await f.exists()) continue;
        final b = await rootBundle.load('assets/sounds/$n.wav');
        await f.writeAsBytes(b.buffer.asUint8List(), flush: true);
      }
    } catch (_) {}
  }

  static AndroidNotificationDetails get _tone => AndroidNotificationDetails(
    'tone$_toneSuffix',
    L10n.tr('تنبيه الصلاة', 'Prayer alert') + _toneName,
    channelDescription: L10n.tr(
      'تنبيه قصير بدل الأذان، ونداء الإقامة',
      'A short tone instead of the adhan, and the iqama call',
    ),
    sound: _toneRaw == null
        ? null
        : RawResourceAndroidNotificationSound(_toneRaw),
    importance: Importance.high,
    priority: Priority.high,
    color: _candle,
    actions: [
      AndroidNotificationAction(
        'prayed',
        L10n.tr('صلّيتها ✓', 'Prayed it ✓'),
        cancelNotification: true,
        showsUserInterface: false,
      ),
    ],
  );

  /// A reminder that reads in full on a Galaxy Watch: the whole text expands (BigText) and the
  /// buttons work from the wrist without opening the phone.
  static AndroidNotificationDetails _ping(Ping p) => AndroidNotificationDetails(
    'reminders',
    L10n.tr('التذكيرات', 'Reminders'),
    channelDescription: L10n.tr(
      'الأذكار والكهف والورد والأيام المباركة',
      'Adhkar, Al-Kahf, wird and occasions',
    ),
    importance: Importance.defaultImportance,
    category: AndroidNotificationCategory.reminder,
    color: _candle,
    styleInformation: p.big == null
        ? null
        : BigTextStyleInformation(
            p.big!,
            contentTitle: p.title,
            summaryText: p.body,
          ),
    actions: [
      for (final (id, label) in p.actions)
        AndroidNotificationAction(
          id,
          label,
          cancelNotification: true,
          showsUserInterface: false,
        ),
    ],
  );

  /// T-86: «محاسبة النفس» has its own channel, and each reminder leaves as the
  /// next one arrives, so a night never piles up in the shade.
  static AndroidNotificationDetails _reflection(Ping p) =>
      AndroidNotificationDetails(
        reflectionChannel,
        L10n.tr('محاسبة النفس', 'Nightly self-reflection'),
        channelDescription: L10n.tr(
          'بعد العشاء، وتتكرر لحد ما تخلّصها',
          'After Isha, repeating until you finish it',
        ),
        importance: Importance.defaultImportance,
        category: AndroidNotificationCategory.reminder,
        color: _candle,
        timeoutAfter: Settings.I.reflectEvery * 60 * 1000,
        styleInformation: BigTextStyleInformation(
          '${p.body}\n\n${p.big}',
          contentTitle: p.title,
        ),
      );
  static const reflectionChannel = 'reflection';

  /// Tonight's questions are answered: the one on screen goes, and the rest of
  /// the night's reminders with it.
  static Future<void> reflectionDone() async {
    if (!kIsWeb) {
      try {
        for (final n in await plugin.getActiveNotifications()) {
          if (n.id != null &&
              (n.channelId == reflectionChannel || n.payload == 'muhasabah')) {
            await plugin.cancel(id: n.id!, tag: n.tag);
          }
        }
      } catch (_) {}
    }
    await rescheduleAll();
  }

  static AndroidNotificationDetails get _soft => _toneRaw == null
      ? AndroidNotificationDetails(
          'reminders',
          L10n.tr('التذكيرات', 'Reminders'),
          channelDescription: L10n.tr(
            'تنبيه قبل الأذان والإقامة والأذكار',
            'Before the adhan, iqama and adhkar',
          ),
          importance: Importance.defaultImportance,
          color: _candle,
        )
      : AndroidNotificationDetails(
          'pre$_toneSuffix',
          L10n.tr('قبل الأذان', 'Before the adhan') + _toneName,
          channelDescription: L10n.tr(
            'تفكير قبل الأذان بدقايق',
            'A reminder minutes before the adhan',
          ),
          sound: RawResourceAndroidNotificationSound(_toneRaw),
          importance: Importance.defaultImportance,
          color: _candle,
        );

  /// T-42: the «الصلاة على النبي ﷺ» reminder has its own channel per sound choice
  /// (a channel's sound is fixed): AWBAH's «صلّ على النبي» voice, the phone's sound, or silent.
  static AndroidNotificationDetails _salawat(Ping p) {
    final snd = Settings.I.salawatSound;
    return AndroidNotificationDetails(
      'salawat_$snd',
      L10n.tr('الصلاة على النبي ﷺ', 'Salawat on the Prophet ﷺ') +
          switch (snd) {
            'voice' => L10n.tr(
              ' · صوت «صلّ على النبي»',
              ' · «Salli ʿala an-Nabi» voice',
            ),
            'silent' => L10n.tr(' · صامت', ' · silent'),
            _ => '',
          },
      channelDescription: L10n.tr(
        'تذكير منفصل بالصلاة على النبي ﷺ كل فترة تختارها',
        'A separate reminder to send blessings on the Prophet ﷺ',
      ),
      sound: snd == 'voice'
          ? const RawResourceAndroidNotificationSound('awbah_salawat')
          : null,
      playSound: snd != 'silent',
      enableVibration: snd != 'silent',
      importance: snd == 'silent'
          ? Importance.low
          : Importance.defaultImportance,
      category: AndroidNotificationCategory.reminder,
      color: _candle,
      styleInformation: p.big == null
          ? null
          : BigTextStyleInformation(p.big!, contentTitle: p.title),
    );
  }

  static DarwinNotificationDetails get _salawatIos =>
      switch (Settings.I.salawatSound) {
        'voice' => const DarwinNotificationDetails(sound: 'awbah_salawat.wav'),
        'silent' => const DarwinNotificationDetails(presentSound: false),
        _ => const DarwinNotificationDetails(),
      };

  /// The browser can't give a notification its own sound, so the open AWBAH tab plays it.
  static String? get _salawatWebSound =>
      Settings.I.salawatSound == 'voice' ? webSoundUrl('awbah_salawat') : null;

  /// Notification time text: Arabic «٥:٠٠ م» style in Arabic, "5:00 PM" in English.
  static String _clock(DateTime t) => L10n.isEn ? fmtTime(t) : fmtTimeAr(t);

  static Future<void> _at(
    int id,
    DateTime when,
    String title,
    String body,
    AndroidNotificationDetails d,
    String payload, {
    bool alarm = false,
    DarwinNotificationDetails? ios,
  }) async {
    if (!when.isAfter(DateTime.now())) return;
    final batch = _batch;
    if (batch != null) {
      batch.add(_Sched(id, when, title, body, d, payload, alarm, ios));
      return;
    }
    await _schedule(_Sched(id, when, title, body, d, payload, alarm, ios));
  }

  static Future<void> _schedule(_Sched x) async {
    final ios = x.ios;
    await plugin.zonedSchedule(
      id: x.id,
      scheduledDate: tz.TZDateTime.from(x.when, tz.local),
      notificationDetails: ios == null
          ? _details(x.d)
          : NotificationDetails(android: x.d, iOS: ios),
      androidScheduleMode: x.alarm
          ? AndroidScheduleMode.alarmClock
          : AndroidScheduleMode.exactAllowWhileIdle,
      title: x.title,
      body: x.body,
      payload: x.payload,
    );
  }

  /// While [rescheduleAll] builds its list, [_at] collects here instead of
  /// scheduling one by one.
  static List<_Sched>? _batch;
  static const _schedKey = 'awbah.scheduled.v1';

  /// Applies [_batch] as a diff against what is already pending: unchanged
  /// notifications stay, only new / changed ones are scheduled and stale ones
  /// cancelled. flutter_local_notifications rewrites its whole saved list on
  /// the main thread for every schedule/cancel, so re-issuing ~120 identical
  /// notifications on each launch/resume froze the UI for seconds (ANR).
  static Future<void> _flushBatch(List<_Sched> items) async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, int> applied = {};
    try {
      final raw = prefs.getString(_schedKey);
      if (raw != null) applied = Map<String, int>.from(jsonDecode(raw) as Map);
    } catch (_) {}
    final pending = {
      for (final r in await plugin.pendingNotificationRequests()) r.id,
    };
    final keep = <String, int>{};
    for (final x in items) {
      final id = applied[x.key];
      if (id != null && pending.contains(id) && !keep.containsValue(id)) {
        keep[x.key] = id;
      }
    }
    final stale = pending.difference(keep.values.toSet());
    final fresh = items.where((x) => !keep.containsKey(x.key)).toList();
    final next = <String, int>{};
    if (stale.length > keep.length) {
      // mostly changed: one wipe is cheaper than many single cancels
      await plugin.cancelAllPendingNotifications();
      for (final x in items) {
        await _schedule(x);
        next[x.key] = x.id;
      }
    } else {
      for (final id in stale) {
        await plugin.cancel(id: id);
      }
      next.addAll(keep);
      final used = keep.values.toSet();
      var spare = 9000;
      for (final x in fresh) {
        var id = x.id;
        if (used.contains(id)) {
          while (used.contains(spare)) {
            spare++;
          }
          id = spare;
        }
        used.add(id);
        await _schedule(x.withId(id));
        next[x.key] = id;
      }
    }
    await prefs.setString(_schedKey, jsonEncode(next));
  }

  /// T-20: the browser PWA — adhan and pre-adhan reminders for the next 36 h,
  /// fired by [WebNotify] while an AWBAH tab is open and permission is granted.
  static Future<void> _rescheduleWeb() async {
    final s = Settings.I;
    final now = PrayerEngine.now();
    final mute = s.muteUntilTime;
    final out = <WebPing>[];
    for (var d = 0; d < 2; d++) {
      final day = PrayerEngine.todayDate().plusDays(d);
      final t = PrayerEngine.forDate(day).times;
      for (final p in [
        Prayer.fajr,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      ]) {
        final a = s.alerts[p.name]!;
        final when = t[p]!;
        if (when.isBefore(now)) continue;
        final name = uiPrayerLabel(p, day);
        final silenced = mute != null && when.isBefore(mute);
        if (a.mode >= 1) {
          out.add(
            WebPing(
              when,
              a.mode >= 2 && !silenced
                  ? L10n.tr(
                      'نداء $name · حيّ على الصلاة',
                      '$name · Come to prayer',
                    )
                  : L10n.tr('دخل وقت $name', '$name has begun'),
              fmtTime(when),
              'adhan-${p.name}',
            ),
          );
        }
        if (a.preMinutes > 0 && !silenced) {
          out.add(
            WebPing(
              when.subtract(Duration(minutes: a.preMinutes)),
              L10n.tr(
                'فاضل ${uiDigits(a.preMinutes)} دقايق على $name',
                '$name in ${a.preMinutes} min',
              ),
              L10n.tr('النداء ${fmtTime(when)}', 'Call at ${fmtTime(when)}'),
              'pre-${p.name}',
            ),
          );
        }
      }
    }
    final sound = _salawatWebSound;
    for (final p in Planner.salawatPings(now: now, max: 30)) {
      out.add(
        WebPing(
          p.when,
          p.title,
          p.body,
          'salawat-${p.when.millisecondsSinceEpoch}',
          sound: sound,
          silent: Settings.I.salawatSound == 'silent',
        ),
      );
    }
    for (final p in Planner.reflectionPings(now, s, days: 2)) {
      out.add(
        WebPing(
          p.when,
          p.title,
          p.body,
          'reflection-${p.when.millisecondsSinceEpoch}',
        ),
      );
    }
    WebNotify.schedule(out);
  }

  /// Rebuild the next 4 days of alarms from the current settings. Called on launch and after any settings change.
  /// Runs one at a time (launch, resume, location and settings can overlap).
  static Future<void> rescheduleAll() {
    AdhanNative.shortcuts();
    NativeText.publish(); // T-50: native screens follow the app language too
    final run = _queue.then((_) => _rescheduleAll());
    _queue = run.catchError((_) {});
    return run;
  }

  static Future<void> _queue = Future.value();

  static Future<void> _rescheduleAll() async {
    // T-61: the dhikr reminders carry the meaning in the app language
    await AdhkarMeanings.load();
    await Muhasabah.I.load();
    if (kIsWeb) return _rescheduleWeb(); // browser: in-page timers (T-20)
    final s = Settings.I;
    // only the scheduled ones (diffed in _flushBatch): an adhan that is
    // ringing right now keeps ringing
    final batch = _batch = <_Sched>[];
    try {
      await _collectAll(s);
    } finally {
      _batch = null;
    }
    await _flushBatch(batch);
  }

  static Future<void> _collectAll(Settings s) async {
    if (!s.ongoingNext) await plugin.cancel(id: 60);
    final now = PrayerEngine.now();
    _adhans = [];
    final mute = s.muteUntilTime;
    var id = 100;
    // 10 days ahead, so the adhan keeps coming even if the app isn't opened for a while
    for (var d = 0; d < 10; d++) {
      final day = PrayerEngine.todayDate().plusDays(d);
      final t = PrayerEngine.forDate(day).times;
      for (final p in [
        Prayer.fajr,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      ]) {
        final a = s.alerts[p.name]!;
        final when = t[p]!;
        final name = uiPrayerLabel(p, day);
        final silenced = mute != null && when.isBefore(mute);
        if (a.mode >= 2 && !silenced) {
          final voice = a.mode == 2 ? 'adhan_short' : s.voiceFor(p);
          // the adhan itself plays from the native AdhanService (floating notification, own volume)
          _adhans.add(
            adhanItem(
              when,
              p.name,
              L10n.tr('نداء $name · حيّ على الصلاة', '$name · Come to prayer'),
              _clock(when),
              voice,
            ),
          );
          id++;
        } else if (a.mode == 1 || (a.mode >= 2 && silenced)) {
          await _at(
            id++,
            when,
            L10n.tr('دخل وقت $name', '$name has begun'),
            _clock(when),
            _tone,
            'prayer:${p.name}',
            alarm: true,
          );
        } else {
          id++;
        }
        if (a.preMinutes > 0) {
          await _at(
            id++,
            when.subtract(Duration(minutes: a.preMinutes)),
            L10n.tr(
              'فاضل ${uiDigits(a.preMinutes)} دقايق على $name',
              '$name in ${a.preMinutes} min',
            ),
            L10n.tr('الأذان ${fmtTimeAr(when)}', 'Adhan ${_clock(when)}'),
            _soft,
            'pre:${p.name}',
          );
        } else {
          id++;
        }
        if (a.iqama) {
          await _at(
            id++,
            when.add(Duration(minutes: a.iqamaAfter)),
            L10n.tr('نداء الإقامة · $name', 'Iqama · $name'),
            L10n.tr(
              'الصفوف بتتسوّى، قوم صلّي',
              'The rows are forming, rise to pray',
            ),
            _tone,
            'iqama:${p.name}',
            alarm: true,
          );
        } else {
          id++;
        }
      }
    }
    // every other reminder comes from the planner: caps, quiet hours, no duplicates
    var pid = 2000;
    // T-67: reminders inside a Khushoo session wait (the adhan never does)
    final held = KhushooMode.I.holdUntil;
    bool waits(DateTime t) => held != null && t.isBefore(held);
    for (final p in Planner.plan(now: now, wird: await _wird())) {
      if (waits(p.when)) continue;
      await _at(
        pid++,
        p.when,
        p.title,
        p.body,
        p.kind == PingKind.reflection ? _reflection(p) : _ping(p),
        p.payload,
      );
    }
    // T-11: the periodic dhikr — a notification, or (Android, opted in) the floating pill
    final ds = Settings.I;
    // without the overlay permission the capsule can't show, so the dhikr
    // still arrives as a quiet notification until the user grants it
    final floating =
        ds.dhikrFloat && OS.android && await AdhanNative.canDrawOverlays();
    if (!floating) {
      for (final p in Planner.dhikrPings(now: now, max: OS.android ? 40 : 12)) {
        if (waits(p.when)) continue;
        await _at(pid++, p.when, p.title, p.body, _ping(p), p.payload);
      }
    }
    // T-42: the separate salawat reminder, with its own voice.
    // T-48: on Android a native self-arming chain (Salawat.kt) keeps it coming
    // every N minutes even if AWBAH is never opened; iOS/web get a batch.
    await AdhanNative.salawat();
    for (final p
        in OS.android
            ? const <Ping>[]
            : Planner.salawatPings(now: now, max: 10)) {
      if (waits(p.when)) continue;
      await _at(
        pid++,
        p.when,
        p.title,
        p.body,
        _salawat(p),
        p.payload,
        ios: _salawatIos,
      );
    }
    // T-39: the capsule uses the synced dhikr interval
    await AdhanNative.sideDhikr(on: floating && ds.effectiveDhikrEvery > 0);
    await AdhanNative.schedule(_adhans);
    await _nextPrayerSurfaces();
    await Wear.sync();
  }

  static Future<WirdState?> _wird() async {
    try {
      final plan = await KhatmaPlan.load();
      if (plan == null || plan.celebrated) return null;
      await QuranMeta.load();
      final m = await ReadMark.load();
      final page = m == null ? 1 : QuranMeta.pageOf(m.s, m.a);
      if (plan.finished(page)) return null;
      await plan.sync(page);
      return WirdState(
        active: true,
        leftToday: plan.leftToday(page),
        target: plan.dayTarget,
      );
    } catch (_) {
      return null;
    }
  }

  /// The upcoming prayers, in order, for the next few days.
  static List<(Prayer, DateTime)> upcoming([int count = 15]) {
    final now = PrayerEngine.now();
    final out = <(Prayer, DateTime)>[];
    for (var d = 0; d < 10 && out.length < count; d++) {
      final day = PrayerEngine.todayDate().plusDays(d);
      final t = PrayerEngine.forDate(day).times;
      for (final p in [
        Prayer.fajr,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
      ]) {
        if (t[p]!.isAfter(now) && out.length < count) out.add((p, t[p]!));
      }
    }
    return out;
  }

  /// What the widgets show on each of the next [count] days: times, dates, the
  /// Moon and the ayah. `from` is the start of that day in the chosen city.
  @visibleForTesting
  static List<Map<String, Object>> widgetDays(
    DateTime now,
    int ramadanDays,
    List<Surah> mushaf, {
    int count = 10,
  }) {
    final s = Settings.I;
    final first = PrayerEngine.todayDate();
    return [
      for (var i = 0; i < count; i++)
        () {
          final day = first.plusDays(i);
          // the time of day the app was opened, so day 0 matches the app itself
          final at = i == 0 ? now : day.add(const Duration(hours: 12));
          final t = PrayerEngine.forDate(day).times;
          final h = HijriCalendar.fromDate(at.plusDays(s.hijriAdjust));
          final moon = MoonPhase.at(at);
          return <String, Object>{
            'from': day.millisecondsSinceEpoch,
            'today': [
              for (final p in Prayer.values)
                {
                  'k': p.name,
                  'n': uiPrayerLabel(p, day),
                  't': t[p]!.millisecondsSinceEpoch,
                  's': fmtTimeUi(t[p]!),
                },
            ],
            'imsak': fmtTimeUi(
              t[Prayer.fajr]!.subtract(const Duration(minutes: 10)),
            ),
            'duha': fmtTimeUi(
              t[Prayer.sunrise]!.add(const Duration(minutes: 15)),
            ),
            'lastThird': fmtTimeUi(PrayerEngine.night(day).$2),
            'hijriDay': '${h.hDay}',
            'hijriMonth': uiHijriMonth(h.hMonth),
            'hijriYear': '${h.hYear}',
            'greg': uiGregorianFull(day),
            'weekday': uiWeekday(day),
            'ramadanDays': h.hMonth == 9
                ? 0
                : ramadanDays > i
                ? ramadanDays - i
                : -1, // just after Ramadan: no countdown until the app opens
            'moonK': moon.illumination,
            'moonWax': moon.waxing,
            'ayah': ?_ayahOfDay(day, mushaf),
          };
        }(),
    ];
  }

  /// Ayah of the day — references only; the text always comes from the bundled
  /// Uthmani Mushaf so it is exact.
  static Map<String, Object>? _ayahOfDay(DateTime date, List<Surah> all) {
    if (all.length != 114) return null;
    const refs = [
      (13, 28),
      (2, 152),
      (94, 5),
      (94, 6),
      (93, 3),
      (93, 5),
      (20, 46),
      (40, 60),
      (16, 128),
      (33, 41),
      (33, 42),
      (2, 153),
      (65, 3),
      (3, 139),
      (39, 53),
      (2, 186),
    ];
    final day = daysBetween(DateTime(date.year), date);
    for (var k = 0; k < refs.length; k++) {
      final (sn, an) = refs[(day + k) % refs.length];
      final t = all[sn - 1].ayat[an - 1];
      if (t.length > 160) continue;
      // Urdu / Persian read the surah's Arabic name; Latin languages the transliteration
      final sName = L10n.isRtl ? all[sn - 1].name : all[sn - 1].displayName;
      return {'t': t, 'sn': sName, 's': sn, 'a': an};
    }
    return null;
  }

  /// Pushes the unified snapshot consumed by all 10 Android home-screen widgets.
  static Future<void> refreshWidgets() async {
    if (kIsWeb) return; // no OS alarms / widgets in the browser PWA
    // what was ticked on a widget a moment ago goes in first: sending clears it there
    await Inbox.drain();
    final s = Settings.I..newDay();
    final now = PrayerEngine.now();
    final today = PrayerEngine.forDate(now).times;
    final h = HijriCalendar.fromDate(now.plusDays(s.hijriAdjust));
    // rough days until Ramadan 1 (0 if currently in Ramadan)
    int ramadanDays = 0;
    if (h.hMonth != 9) {
      DateTime probe = now;
      for (var d = 1; d <= 360; d++) {
        probe = now.plusDays(d);
        final ph = HijriCalendar.fromDate(probe.plusDays(s.hijriAdjust));
        if (ph.hMonth == 9 && ph.hDay == 1) {
          ramadanDays = d;
          break;
        }
      }
    }
    // nothing read yet: the same «آية · صفحة · جزء» line as later, so the
    // widget never repeats its own «touch to open» hint (T-31 copy audit)
    String wirdTitle = L10n.tr('ابدأ من الفاتحة', 'Start from Al-Fatihah');
    String wirdSub = L10n.tr(
      'الآية ١، صفحة ١، الجزء ١',
      'Ayah 1, page 1, juz 1',
    );
    var wirdPage = 1, wirdJuz = 1;
    var wirdFresh = true;
    String wirdRoute = 'quran:1:1';
    try {
      final m = await ReadMark.load();
      if (m != null) {
        await QuranMeta.load();
        final all = await Quran.load();
        final surah = all[m.s - 1];
        final page = QuranMeta.pageOf(m.s, m.a);
        final juz = QuranMeta.juzOf(m.s, m.a);
        wirdTitle = L10n.isEn && L10n.isRtl
            ? L10n.t('Surah ${surah.name}')
            : surah.titled;
        wirdSub = L10n.isEn
            ? L10n.t('Ayah ${m.a}, page $page, juz $juz')
            : 'الآية ${arabicDigits(m.a)}، صفحة ${arabicDigits(page)}، الجزء ${arabicDigits(juz)}';
        wirdPage = page;
        wirdJuz = juz;
        wirdRoute = 'quran:${m.s}:${m.a}';
        wirdFresh = false;
      }
    } catch (_) {}

    List<Surah> mushaf = const [];
    try {
      mushaf = await Quran.load();
    } catch (_) {}

    List<Map<String, String>> dhikr(Chapter ch) => [
      for (final d in ch.items.take(8))
        {
          'c': L10n.isEn
              ? L10n.t(hisnMoreEn[ch.title] ?? ch.displayName)
              : ch.title,
          't': d.text,
          's': d.source,
        },
    ];
    // The Dhikr widget picks the list of its hour: morning 4–12, general 12–15
    // (no sleep adhkar at midday), evening 15–21, sleep 21–4
    final dhikrSets = {
      'morning': dhikr(chapters[0]),
      'general': [
        for (final t in Planner.dhikrPool)
          {'c': L10n.tr('ذكر', 'Dhikr'), 't': t, 's': ''},
      ],
      'evening': dhikr(chapters[1]),
      'sleep': dhikr(chapters[2]),
    };

    final upcomingList = upcoming(50);
    final payload = {
      'upcoming': [
        for (final e in upcomingList)
          {
            'k': e.$1.name,
            'n': uiPrayerLabel(e.$1, e.$2),
            't': e.$2.millisecondsSinceEpoch,
            's': fmtTimeUi(e.$2),
            'm': voiceTitle(s.voiceFor(e.$1), ar: !L10n.isEn),
          },
      ],
      // T-80: ten days ready-made, so the widgets turn over by themselves
      'days': widgetDays(now, ramadanDays, mushaf),
      'today': [
        for (final p in Prayer.values)
          {
            'k': p.name,
            'n': uiPrayerLabel(p, now),
            't': today[p]!.millisecondsSinceEpoch,
            's': fmtTimeUi(today[p]!),
          },
      ],
      'city': L10n.city(s.city),
      'nextAfterName': upcomingList.length > 1
          ? uiPrayerLabel(upcomingList[1].$1, upcomingList[1].$2)
          : '',
      'nextAfterTime': upcomingList.length > 1
          ? fmtTimeUi(upcomingList[1].$2)
          : '',
      'streak': s.streak,
      'prayed': s.prayedToday,
      'tasbih': s.tasbihTotal,
      'wirdTitle': wirdTitle,
      'wirdSub': wirdSub,
      'wirdPage': wirdPage,
      'wirdJuz': wirdJuz,
      'wirdFresh': wirdFresh,
      'accent': s.accent,
      'wirdRoute': wirdRoute,
      'dhikrSets': dhikrSets,
      // Qibla widget: the city and the muezzin of the next prayer
      'lat': s.lat,
      'lng': s.lng,
      'muezzin': upcomingList.isEmpty
          ? ''
          : voiceTitle(s.voiceFor(upcomingList.first.$1), ar: !L10n.isEn),
    };
    await NativeFiles.updateWidget(jsonEncode(payload));
  }

  /// Home-screen widget data, and (optionally) a silent persistent countdown notification that
  /// hands over to the next prayer by itself: each one is scheduled at a prayer time and expires at the next.
  static Future<void> _nextPrayerSurfaces() async {
    final list = upcoming(15); // persistent-notification chain (ids 60-75)
    await refreshWidgets();
    if (!Settings.I.ongoingNext || list.isEmpty) return;
    AndroidNotificationDetails d(DateTime target, Duration life) =>
        AndroidNotificationDetails(
          'next_prayer',
          L10n.tr('الصلاة القادمة', 'Next prayer'),
          channelDescription: L10n.tr(
            'العدّ للصلاة الجاية',
            'A pinned countdown to the next prayer',
          ),
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          playSound: false,
          enableVibration: false,
          onlyAlertOnce: true,
          showWhen: true,
          when: target.millisecondsSinceEpoch,
          usesChronometer: true,
          chronometerCountDown: true,
          color: _candle,
          timeoutAfter: life.inMilliseconds,
          visibility: NotificationVisibility.public,
        );
    final now = DateTime.now();
    await plugin.show(
      id: 60,
      title: L10n.tr(
        'الصلاة القادمة: ${prayerLabel(list[0].$1, list[0].$2)}',
        'Next prayer: ${uiPrayerLabel(list[0].$1, list[0].$2)}',
      ),
      body: L10n.tr(
        'الأذان ${fmtTimeAr(list[0].$2)}',
        'Adhan ${_clock(list[0].$2)}',
      ),
      notificationDetails: NotificationDetails(
        android: d(list[0].$2, list[0].$2.difference(now)),
      ),
    );
    for (var i = 0; i + 1 < list.length; i++) {
      final (p, at) = list[i + 1];
      await _at(
        61 + i,
        list[i].$2.add(const Duration(seconds: 2)),
        L10n.tr(
          'الصلاة القادمة: ${prayerLabel(p, at)}',
          'Next prayer: ${uiPrayerLabel(p, at)}',
        ),
        L10n.tr('الأذان ${fmtTimeAr(at)}', 'Adhan ${_clock(at)}'),
        d(at, at.difference(list[i].$2)),
        'next',
      );
    }
  }

  /// Silence the adhan until [until] (the AlMosaly "سكون" options). Null clears it.
  static Future<void> muteUntil(DateTime? until) async {
    Settings.I.muteUntil = until?.toIso8601String() ?? '';
    await Settings.I.save();
    await rescheduleAll();
  }

  /// Schedules a real adhan one minute from now, to test it with the screen locked.
  static Future<void> testInOneMinute({String? voice, Prayer? prayer}) async {
    final p = prayer ?? Prayer.maghrib;
    final v = voice ?? Settings.I.voiceFor(p);
    final label = prayer == null
        ? L10n.tr('نداء تجريبي من أوبة', 'AWBAH test call')
        : L10n.tr(
            'نداء ${prayerNames[p]} التجريبي',
            '${L10n.prayer(p)} test call',
          );
    await AdhanNative.schedule([
      ..._adhans,
      adhanItem(
        DateTime.now().add(const Duration(minutes: 1)),
        p.name,
        label,
        L10n.tr(
          'وصلك والشاشة مقفولة؟ يبقى أوبة جاهزة',
          'Reached you with the screen locked? AWBAH is ready',
        ),
        v,
      ),
    ]);
  }

  /// Plays the adhan once right now, exactly as it will come at prayer time.
  /// Fires one notification right now, exactly as it will come (channel, sound, buttons, full text):
  /// the «جرّب الإشعارات» screen in settings.
  static Future<void> preview(String what) async {
    Future<void> show(
      int id,
      String title,
      String body,
      AndroidNotificationDetails d,
      String payload,
    ) => kIsWeb
        // Browser: a real system notification through the service worker.
        ? WebNotify.show(title, body, 'preview-$payload')
        : plugin.show(
            id: id,
            title: title,
            body: body,
            notificationDetails: _details(d),
            payload: payload,
          );
    final now = DateTime.now();
    switch (what) {
      case 'adhan':
        return testAdhan();
      case 'tone':
        return show(
          30,
          L10n.tr('دخل وقت المغرب', 'Maghrib has begun'),
          _clock(now),
          _tone,
          'prayer:maghrib',
        );
      case 'pre':
        return show(
          31,
          L10n.tr('فاضل ١٠ دقايق على المغرب', 'Maghrib in 10 minutes'),
          L10n.tr(
            'الأذان ${fmtTimeAr(now.add(const Duration(minutes: 10)))}',
            'Adhan ${_clock(now.add(const Duration(minutes: 10)))}',
          ),
          _soft,
          'pre:maghrib',
        );
      case 'iqama':
        return show(
          32,
          L10n.tr('نداء الإقامة · المغرب', 'Iqama · Maghrib'),
          L10n.tr(
            'الصفوف بتتسوّى، قوم صلّي',
            'The rows are forming, rise to pray',
          ),
          _tone,
          'iqama:maghrib',
        );
      case 'morning':
        final p = Ping(
          PingKind.morning,
          now,
          L10n.tr('أذكار الصباح', 'Morning adhkar'),
          L10n.tr(
            'صباحك يبتدي بذكر ربنا · الأذكار كلها جوّه',
            'Your morning opens with dhikr · all inside',
          ),
          big: adhkarDigest(chapters[0]),
          payload: 'adhkar:morning',
          actions: [('read_morning', L10n.tr('قريتها ✓', 'Read them ✓'))],
        );
        return show(33, p.title, p.body, _ping(p), p.payload);
      case 'evening':
        final p = Ping(
          PingKind.evening,
          now,
          L10n.tr('أذكار المساء', 'Evening adhkar'),
          L10n.tr(
            'المسا داخل · دقايق مع أذكار المساء',
            'Evening is near · a few minutes with the evening adhkar',
          ),
          big: adhkarDigest(chapters[1]),
          payload: 'adhkar:evening',
          actions: [('read_evening', L10n.tr('قريتها ✓', 'Read them ✓'))],
        );
        return show(34, p.title, p.body, _ping(p), p.payload);
      case 'kahf':
        final p = Ping(
          PingKind.kahf,
          now,
          L10n.tr('سورة الكهف', 'Surah Al-Kahf'),
          L10n.tr(
            'نور ما بين الجمعتين · اقرا الكهف قبل الصلاة',
            'Light between two Fridays · read Al-Kahf before Jumu\'ah',
          ),
          big: L10n.tr(
            '«من قرأ سورة الكهف في يوم الجمعة أضاء له من النور ما بين الجمعتين»\nرواه الحاكم والبيهقي، وصحّحه الألباني',
            '“Whoever reads Surah Al-Kahf on Friday will have a light shining for him between the two Fridays.”\nNarrated by al-Hakim & al-Bayhaqi (sahih)',
          ),
          payload: 'quran:18',
        );
        return show(35, p.title, p.body, _ping(p), p.payload);
      case 'wird':
        final p = Ping(
          PingKind.wird,
          now,
          L10n.tr('وِرد النهارده لسه مفتوح', 'Today\'s portion is still open'),
          L10n.tr('٥ صفحات وتقفله', '5 pages to close it'),
          payload: 'khatma',
        );
        return show(36, p.title, p.body, _ping(p), p.payload);
      case 'occasion':
        final p = Ping(
          PingKind.occasion,
          now,
          L10n.tr('بكرة يوم عرفة', 'Tomorrow is the Day of Arafah'),
          L10n.tr(
            'صيامه بيكفّر السنة اللي فاتت واللي جاية',
            'Fasting it expiates the past year and the coming one',
          ),
          big: L10n.tr(
            '«صيام يوم عرفة أحتسب على الله أن يكفّر السنة التي قبله والسنة التي بعده»\nرواه مسلم',
            '“Fasting the Day of Arafah, I hope from Allah it will expiate the year before it and the year after it.”\nNarrated by Muslim',
          ),
          payload: 'occasion',
        );
        return show(37, p.title, p.body, _ping(p), p.payload);
      case 'salawat':
        final p = Planner.salawatPings(
          now: DateTime(now.year, now.month, now.day),
          hours: 48,
          max: 1,
        ).firstOrNull;
        final title =
            p?.title ??
            L10n.tr('صلِّ على النبي ﷺ', 'Send blessings on the Prophet ﷺ');
        final body =
            p?.body ??
            L10n.tr(
              'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
              'O Allah, send blessings and peace upon our Prophet Muhammad',
            );
        if (kIsWeb) {
          final snd = _salawatWebSound;
          await WebNotify.show(
            title,
            body,
            'preview-salawat',
            silent: snd != null || Settings.I.salawatSound == 'silent',
          );
          if (snd != null) WebNotify.play(snd);
          return;
        }
        final ping = Ping(
          PingKind.salawat,
          now,
          title,
          body,
          big: p?.big,
          payload: 'salawat',
        );
        return plugin.show(
          id: 38,
          title: title,
          body: body,
          notificationDetails: NotificationDetails(
            android: _salawat(ping),
            iOS: _salawatIos,
          ),
          payload: 'salawat',
        );
      case 'chime':
        return NativeFiles.chime();
    }
  }

  static Future<void> testAdhan() async {
    if (kIsWeb) {
      await WebNotify.show(
        L10n.tr('نداء تجريبي من أوبة', 'AWBAH test call'),
        L10n.tr(
          'لو وصلك ده، هيوصلك الأذان في وقت كل صلاة',
          'If this reached you, the adhan will reach you at every prayer',
        ),
        'adhan-test',
      );
      return;
    }
    await _testAdhanNative();
  }

  static Future<void> _testAdhanNative() => AdhanNative.fireNow(
    adhanItem(
      DateTime.now(),
      'maghrib',
      L10n.tr('نداء تجريبي من أوبة', 'AWBAH test call'),
      L10n.tr(
        'لو سمعته دلوقتي، هتسمعه في وقت كل صلاة',
        'Hear it now, and you will hear it at every prayer',
      ),
      Settings.I.adhanVoice,
    ),
  );

  /// Dispatches a system notification whenever a new official Awbah release drops on GitHub.
  /// Returns true only when permission is granted and the OS notification was submitted.
  static Future<bool> notifyUpdate(String version, String notes) async {
    try {
      if (kIsWeb) return false;
      if ((OS.android || OS.ios) && !await notificationsOk()) return false;
      final cleanNotes = userNotes(notes, ar: !L10n.isEn);
      final title = L10n.tr(
        'نزل تحديث جديد لأوبة · v$version',
        'A new AWBAH update · v$version',
      );
      final summary = cleanNotes.isEmpty
          ? L10n.tr(
              'اضغط لتحميل أحدث إصدار من أوبة ومشاهدة المميزات الجديدة',
              'Tap to get the latest AWBAH and see what’s new',
            )
          : cleanNotes.split('\n').first.replaceFirst('• ', '').trim();
      final android = AndroidNotificationDetails(
        'awbah_updates',
        L10n.tr('تحديثات أوبة', 'AWBAH updates'),
        channelDescription: L10n.tr(
          'تنبيهات عند نزول إصدار جديد من تطبيق أوبة',
          'Alerts when a new AWBAH version is out',
        ),
        importance: Importance.high,
        priority: Priority.high,
        color: Tone.sage,
        styleInformation: cleanNotes.isEmpty
            ? null
            : BigTextStyleInformation(cleanNotes, contentTitle: title),
      );
      await plugin.show(
        id: 940,
        title: title,
        body: summary,
        notificationDetails: NotificationDetails(
          android: android,
          iOS: DarwinNotificationDetails(),
        ),
        payload: 'update',
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// The native adhan player (AdhanService.kt).
class AdhanNative {
  static const _ch = MethodChannel('awbah/adhan');

  static Map<String, dynamic> _config(List<Map<String, dynamic>> items) => {
    'items': items,
    'volume': Settings.I.adhanVolume,
    'loud': Settings.I.adhanLoud,
    'stopVolume': Settings.I.adhanStopVolume,
    'stopPower': Settings.I.adhanStopPower,
    'stopFlip': Settings.I.adhanStopFlip,
    'stopShake': Settings.I.adhanStopShake,
    'vibrate': Settings.I.vibrate,
    'quietPrayer': Settings.I.quietDuringPrayer,
    'quietPrayerMode': Settings.I.quietPrayerMode,
    'quietPrayerAfter': Settings.I.quietPrayerAfter,
    'quietPrayerDur': Settings.I.quietPrayerDuration,
  };

  static Future<void> schedule(List<Map<String, dynamic>> items) async {
    try {
      await _ch.invokeMethod('schedule', {'json': jsonEncode(_config(items))});
    } catch (_) {}
  }

  /// T-11: configure the floating dhikr pill (Android, SideDhikr.kt). Off unless the
  /// user chose it AND granted "display over other apps".
  static Future<void> sideDhikr({required bool on}) async {
    if (!OS.android) {
      SideDhikrOverlay.I.sync();
      return;
    }
    final s = Settings.I;
    final t = PrayerEngine.forDate(PrayerEngine.now()).times;
    final f = t[Prayer.fajr]!;
    final poolItems = sideAdhkarFor(DateTime.now(), adjust: s.hijriAdjust);
    await AdhkarMeanings.load(); // T-50: the capsule's meaning line
    await HisnTakhrij.load(); // T-63: the isnad word
    try {
      await _ch.invokeMethod('sideDhikr', {
        'json': jsonEncode({
          'on': on,
          'every': s.effectiveDhikrEvery * 60,
          'from': f.hour * 60 + f.minute + 30,
          'to': s.quietFrom >= 24 * 60 ? 24 * 60 - 1 : s.quietFrom,
          'pool': [for (final d in poolItems) d.capsuleText],
          'items': [
            // T-62: the native capsule names the kind (دعاء / ذكر / قرآن…)
            // at the start of its second line
            for (final d in poolItems)
              {
                't': d.capsuleText, // ≤ 160, cut at a word
                // T-62/T-63: «دعاء، حسنه الألباني، …» (kind · isnad · meaning)
                's': d.capsuleLine,
              },
          ],
          // T-39: the user's look for the capsule (validated again natively)
          'secs': s.sideSecs,
          'font': s.sideFont,
          'size': s.sideSize,
          'left': s.sideLeft,
          'pos': s.sidePos,
          'alpha': s.sideOpacity,
          'lines': s.sideLines,
        }),
      });
    } catch (_) {}
  }

  /// T-48: configure the native salawat chain (Android). Rules match
  /// [Planner.salawatPings]; adhan times for two weeks let it keep away from them.
  static Future<void> salawat() async {
    if (!OS.android) return;
    final s = Settings.I;
    final adhans = <String, List<int>>{};
    final today = PrayerEngine.todayDate();
    for (var d = 0; d < 14; d++) {
      final day = today.plusDays(d);
      final t = PrayerEngine.forDate(day, s).times;
      String two(int v) => v.toString().padLeft(2, '0');
      adhans['${day.year}-${two(day.month)}-${two(day.day)}'] = [
        for (final p in const [
          Prayer.fajr,
          Prayer.dhuhr,
          Prayer.asr,
          Prayer.maghrib,
          Prayer.isha,
        ])
          t[p]!.millisecondsSinceEpoch,
      ];
    }
    final snd = s.salawatSound;
    try {
      await _ch.invokeMethod('salawat', {
        'json': jsonEncode({
          'on': s.salawatEvery > 0,
          'every': s.salawatEvery,
          'from': s.salawatFrom,
          'stop': s.salawatTo < s.quietFrom ? s.salawatTo : s.quietFrom,
          'friday': s.salawatFriday,
          'sound': snd,
          'title': L10n.tr(
            'صلِّ على النبي ﷺ',
            'Send blessings on the Prophet ﷺ',
          ),
          'chName':
              L10n.tr('الصلاة على النبي ﷺ', 'Salawat on the Prophet ﷺ') +
              switch (snd) {
                'voice' => L10n.tr(
                  ' · صوت «صلّ على النبي»',
                  ' · «Salli ʿala an-Nabi» voice',
                ),
                'silent' => L10n.tr(' · صامت', ' · silent'),
                _ => '',
              },
          'chDesc': L10n.tr(
            'تذكير منفصل بالصلاة على النبي ﷺ كل فترة تختارها',
            'A separate reminder to send blessings on the Prophet ﷺ',
          ),
          'items': [
            for (final (b, big) in Planner.salawatTexts()) {'b': b, 'big': big},
          ],
          'adhans': adhans,
        }),
      });
    } catch (_) {}
  }

  /// T-28: show one «نسمة ذكر» capsule now (settings «جرّب»).
  static Future<void> sideDhikrPreview() async {
    if (!OS.android) {
      SideDhikrOverlay.I.previewNow();
      return;
    }
    try {
      await _ch.invokeMethod('sideDhikrPreview');
    } catch (_) {}
  }

  static Future<bool> canDrawOverlays() async {
    if (!OS.android) return false;
    try {
      return await _ch.invokeMethod<bool>('overlayGranted') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> overlayAccess() async {
    try {
      await _ch.invokeMethod('overlayAccess');
    } catch (_) {}
  }

  static Future<void> fireNow(Map<String, dynamic> item) async {
    try {
      await _ch.invokeMethod('fireNow', {'json': jsonEncode(item)});
    } catch (_) {}
  }

  /// 20 seconds of [voice] at [volume], through the same player and stream as the real adhan.
  static Future<void> preview(String voice, double volume) async {
    if (kIsWeb) {
      // Browser: play the chosen adhan through the shared player.
      final url = remoteAdhanById(voice)?.url ?? webSoundUrl(voice);
      await Listen.player.setVolume(volume.clamp(0.0, 1.0));
      return Listen.toggle('adhan-preview:$voice', url);
    }
    try {
      await _ch.invokeMethod('preview', {
        'json': jsonEncode({
          ...Notify.adhanItem(
            DateTime.now(),
            'maghrib',
            L10n.tr('معاينة الأذان', 'Adhan preview'),
            voiceTitle(voice),
            voice,
          ),
          'volume': volume,
        }),
      });
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await _ch.invokeMethod('stop');
    } catch (_) {}
  }

  /// The route a tapped adhan notification opened the app with ("adhan:fajr"), once.
  static Future<String?> launchRoute() async {
    try {
      return await _ch.invokeMethod<String>('launchRoute');
    } catch (_) {
      return null;
    }
  }

  static String? _shortcutLang;

  /// T-79: the shortcuts behind a long press on AWBAH's icon (Android, iOS),
  /// in the app's language. The web app has its own in `manifest.json`.
  static Future<void> shortcuts() async {
    if (kIsWeb || _shortcutLang == L10n.lang) return;
    _shortcutLang = L10n.lang;
    try {
      await _ch.invokeMethod('shortcuts', {
        'mushaf': L10n.tr('المصحف', 'Mushaf'),
        'tasmee': L10n.tr('التسميع', 'Tasmee'),
        'adhkar': L10n.tr('الأذكار', 'Adhkar'),
        'tab:3': L10n.tr('القبلة', 'Qibla'),
      });
    } catch (_) {}
  }

  static void onRoute(void Function(String) go) => _ch.setMethodCallHandler((
    c,
  ) async {
    if (c.method == 'route' && c.arguments is String) go(c.arguments as String);
    return null;
  });

  static Future<bool> dndGranted() async {
    try {
      return await _ch.invokeMethod<bool>('dndGranted') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> dndAccess() async {
    try {
      await _ch.invokeMethod('dndAccess');
    } catch (_) {}
  }
}

/// One notification [Notify.rescheduleAll] wants pending; [key] identifies it
/// independent of its id so an unchanged one is never re-issued.
class _Sched {
  const _Sched(
    this.id,
    this.when,
    this.title,
    this.body,
    this.d,
    this.payload,
    this.alarm,
    this.ios,
  );
  final int id;
  final DateTime when;
  final String title, body, payload;
  final AndroidNotificationDetails d;
  final bool alarm;
  final DarwinNotificationDetails? ios;

  String get key => [
    when.millisecondsSinceEpoch,
    tz.local.name,
    title,
    body,
    payload,
    d.channelId,
    d.sound?.sound,
    d.playSound,
    d.importance.value,
    alarm,
    ios?.sound,
    ios?.presentSound,
  ].join('|');

  _Sched withId(int i) => _Sched(i, when, title, body, d, payload, alarm, ios);
}
