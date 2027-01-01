import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import '../widgets/profile_face.dart';
import '../widgets/account_dialogs.dart';
import '../widgets/google_badge.dart';
import '../widgets/header_veil.dart';
import '../widgets/logo.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import '../data/quran.dart';
import '../services/achievements.dart';
import '../services/auto_backup.dart';
import '../services/drive_backup.dart';
import '../services/local_backup.dart';
import '../services/updates.dart';
import 'about.dart';
import 'achievements_screen.dart';
import 'more.dart';
import 'settings_hub.dart';
import '../services/haptics.dart';
import '../services/os.dart';
import '../widgets/pro_list.dart';
import '../widgets/sky_tile.dart';

/// Profile: who you are, your streak and your week, and the doors to your settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.signIn = false});

  /// Opened by a «Sign in with Google» button: start signing in right away.
  final bool signIn;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final sc = ScrollController();
  int khatmas = 0;

  @override
  void initState() {
    super.initState();
    LocalBackup.I.addListener(_refresh);
    if (DriveBackup.available) {
      DriveBackup.I.init().then((_) {
        final d = DriveBackup.I;
        if (widget.signIn && mounted && !d.linked && !d.busy) _googleSignIn();
      });
    }
    KhatmaPlan.load().then(
      (p) => mounted ? setState(() => khatmas = p?.completed ?? 0) : null,
    );
  }

  void _refresh() => mounted ? setState(() {}) : null;

  @override
  void dispose() {
    LocalBackup.I.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _exportBackup() async {
    final saved = await LocalBackup.I.exportToDevice();
    if (!mounted) return;
    if (saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(
            L10n.tr(
              'اتحفظ ملف النسخة في المكان اللي اخترته.',
              'Backup saved in the folder you chose.',
            ),
            style: SK.t(13),
          ),
        ),
      );
    } else if (LocalBackup.I.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(LocalBackup.I.error!, style: SK.t(13)),
        ),
      );
    }
  }

  Future<void> _importBackup() async {
    final restored = await LocalBackup.I.importFromDevice();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        content: Text(
          restored
              ? L10n.tr(
                      'اترجّع سجلّك على الجهاز ده ✓',
                      'Your data is restored on this device ✓',
                    ) +
                    LocalBackup.I.voicesNote
              : (LocalBackup.I.error ??
                    L10n.tr('ما اخترتش ملف نسخة.', 'No backup file selected.')),
          style: SK.t(13),
        ),
      ),
    );
  }

  Future<void> _moveToAwbah() async {
    final saveFirst = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: Glass(
          radius: 26,
          tint: SK.plum.withValues(alpha: 0.94),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ProIcon('download'),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      L10n.tr('الانتقال إلى أوبة', 'Move to AWBAH'),
                      style: SK.t(18.5, w: FontWeight.w500),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                L10n.tr(
                  'ننصح بحفظ نسخة محلية قبل الانتقال: التحديث داخل التطبيق القديم يحتفظ ببياناته تلقائيًا، لكن تطبيق أوبة الجديد له معرّف مختلف ولن ينقل Android بياناته الخاصة. احفظ ملف JSON في Downloads أو مجلد تختاره، ثم اختر «استرجاع نسخة» في أوبة. يمكنك متابعة الانتقال بدون نسخة.',
                  'We recommend saving a local backup before moving: updates to this same legacy app keep its data, but the new AWBAH app has a different package ID and Android will not transfer private data. Save the JSON file in Downloads or another folder, then choose Restore Backup in AWBAH. You can continue without a backup.',
                ),
                style: SK.t(13.5, c: SK.text2, h: 1.6),
              ),
              const SizedBox(height: 16),
              PearlButton(
                L10n.tr('احفظ نسخة أولًا', 'Save backup first'),
                onTap: () => Navigator.pop(dialogContext, true),
                height: 44,
              ),
              const SizedBox(height: 8),
              GlassButton(
                L10n.tr('تابع دون نسخة', 'Continue without backup'),
                onTap: () => Navigator.pop(dialogContext, false),
                height: 42,
              ),
              const SizedBox(height: 2),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, null),
                child: Text(
                  L10n.tr('إلغاء', 'Cancel'),
                  style: SK.t(13, c: SK.text3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || saveFirst == null) return;
    if (saveFirst) {
      final saved = await LocalBackup.I.exportToDevice();
      if (!mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: SK.plum,
            content: Text(
              LocalBackup.I.error ??
                  L10n.tr(
                    'ما اتحفظتش نسخة؛ هتقدر تكمل من غيرها.',
                    'No backup was saved; you can continue without one.',
                  ),
              style: SK.t(13),
            ),
          ),
        );
      }
    }

    final migration = await UpdateChecker.latestAwbahMigration();
    if (!mounted) return;
    if (migration == null || !migration.hasDirectDownload) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(
            L10n.tr(
              'نسخة أوبة الجديدة غير متاحة للتنزيل الآن.',
              'The new AWBAH app is not available to download right now.',
            ),
            style: SK.t(13),
          ),
        ),
      );
      return;
    }
    await showUpdateSheet(context, migration, migration: true);
  }

  Future<void> _googleSignIn() async {
    Haptics.selectionClick();
    final d = DriveBackup.I;
    final ok = await d.signIn(
      restoreIfPresent: true,
      backupIfMissing: true,
      confirmRestore: (at) => askRestoreFromDrive(context, at),
    );
    if (!mounted) return;
    final msg = !ok
        ? (d.error ?? L10n.tr('ماحصلش حاجة.', 'Nothing changed.'))
        : d.lastRestoreFoundBackup
        ? L10n.tr(
            'تم تسجيل الدخول ومزامنة الاسم وصورة البروفايل واسترجاع نسختك ✓',
            'Signed in, synced name & photo, and restored your backup ✓',
          )
        : d.lastSync != null
        ? L10n.tr(
            'تم تسجيل الدخول ومزامنة الاسم وصورة البروفايل وحفظ نسختك ✓',
            'Signed in, synced name & photo, and backed up your data ✓',
          )
        : L10n.tr(
            'تم تسجيل الدخول بحساب Google ومزامنة الاسم والصورة ✓',
            'Signed in with Google and synced profile info ✓',
          );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        content: Text(msg, style: SK.t(13)),
      ),
    );
  }

  Future<void> _deleteDriveCopy() async {
    if (!await confirmDeleteDriveCopy(context)) return;
    final d = DriveBackup.I;
    final ok = await d.deleteCloudCopy();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        content: Text(
          ok
              ? L10n.tr(
                  'اتمسحت نسختك من Drive وخرجنا من حسابك. سجلّك على الجهاز ده زي ما هو.',
                  'Your Drive copy is deleted and you are signed out. Your data here is unchanged.',
                )
              : (d.error ??
                    L10n.tr(
                      'ماقدرناش نمسح النسخة.',
                      'Could not delete the copy.',
                    )),
          style: SK.t(13),
        ),
      ),
    );
  }

  Future<void> _drive(bool restore) async {
    Haptics.selectionClick();
    final d = DriveBackup.I;
    final ok = restore ? await d.restore() : await d.backup();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        content: Text(
          ok
              ? (restore
                    ? L10n.tr(
                            'اترجّعت نسختك من Drive ✓',
                            'Restored from Drive ✓',
                          ) +
                          LocalBackup.I.voicesNote
                    : L10n.tr(
                        'اتحفظت نسخة على Drive ✓',
                        'Backed up to Drive ✓',
                      ))
              : (d.error ?? L10n.tr('ماحصلش حاجة.', 'Nothing changed.')),
          style: SK.t(13),
        ),
      ),
    );
  }

  // T-77: the page reads top to bottom: who you are · your day · your record ·
  // your backups · settings · leaving. Every section is the same plain list.

  Widget _error(String? text) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Text(text, style: SK.t(12, c: SK.danger, h: 1.45)),
        );

  Widget _accountSection() => ListenableBuilder(
    listenable: Listenable.merge([DriveBackup.I, LocalBackup.I]),
    builder: (context, _) {
      final d = DriveBackup.I;
      final name = Settings.I.name.trim();
      final who = d.displayAccount;
      final email = d.accountEmail ?? '';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProGroup(
            children: [
              if (DriveBackup.available && !d.linked)
                ProRow(
                  icon: 'user',
                  leading: const SizedBox(
                    width: 30,
                    child: Center(child: GoogleBadge(size: 24)),
                  ),
                  title: d.busy
                      ? L10n.tr(
                          'جارٍ الاتصال بـ Google…',
                          'Signing in with Google…',
                        )
                      : L10n.tr(
                          'تسجيل الدخول بحساب Google',
                          'Sign in with Google',
                        ),
                  sub: L10n.tr(
                    'سجلّك يتحفظ ويرجع على أي جهاز',
                    'Keeps your record, on any device',
                  ),
                  onTap: d.busy ? null : _googleSignIn,
                ),
              if (d.linked)
                ProRow(
                  icon: 'user',
                  leading: const SizedBox(
                    width: 30,
                    child: Center(child: GoogleBadge(size: 24)),
                  ),
                  title: who.isNotEmpty
                      ? who
                      : L10n.tr('حساب Google مرتبط', 'Google connected'),
                  sub: email == who ? null : email,
                  trailing: Text(
                    L10n.tr('متصل ✓', 'Connected ✓'),
                    style: SK.t(12, w: FontWeight.w600, c: SK.candle),
                  ),
                ),
              ProRow(
                icon: 'edit',
                title: L10n.tr('تغيير الاسم', 'Change name'),
                value: name,
                onTap: _rename,
              ),
              // the browser has nowhere to keep a picture
              if (!kIsWeb)
                ProRow(
                  icon: 'image',
                  title: L10n.tr('تغيير الصورة', 'Change photo'),
                  onTap: _photoChoices,
                ),
            ],
          ),
          _error(d.error),
        ],
      );
    },
  );

  bool get _hasPhoto {
    final own = LocalBackup.I.profilePhoto;
    return own == null
        ? (DriveBackup.I.accountPhotoUrl ?? '').isNotEmpty
        : own.isNotEmpty;
  }

  /// One place for the picture: another one, Google's, or none.
  Future<void> _photoChoices() async {
    final google =
        DriveBackup.I.linked &&
        (DriveBackup.I.accountPhotoUrl ?? '').isNotEmpty;
    if (!_hasPhoto && !google) return _pickProfilePhoto();
    final pick = await showModalBottomSheet<Future<void> Function()>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          14,
          0,
          14,
          14 + MediaQuery.paddingOf(ctx).bottom,
        ),
        child: Glass(
          radius: 26,
          tint: SK.plum.withValues(alpha: 0.94),
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProGroup(
                children: [
                  ProRow(
                    icon: 'image',
                    title: L10n.tr('اختار من الجهاز', 'Choose from device'),
                    onTap: () => Navigator.pop(ctx, _pickProfilePhoto),
                  ),
                  if (google)
                    ProRow(
                      icon: 'user',
                      title: L10n.tr(
                        'استخدم اسمي وصورتي من Google',
                        'Use my Google name and photo',
                      ),
                      onTap: () => Navigator.pop(ctx, _useGoogleIdentity),
                    ),
                  if (_hasPhoto)
                    ProRow(
                      icon: 'trash',
                      title: L10n.tr('شيل الصورة', 'Remove photo'),
                      danger: true,
                      onTap: () =>
                          Navigator.pop(ctx, LocalBackup.I.removeProfilePhoto),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await pick?.call();
  }

  Widget _backupSection() => ListenableBuilder(
    listenable: Listenable.merge([DriveBackup.I, LocalBackup.I, AutoBackup.I]),
    builder: (context, _) {
      final d = DriveBackup.I, l = LocalBackup.I, w = AutoBackup.I;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (d.linked) ...[
            ProGroup(
              children: [
                ProRow(
                  icon: 'cloud',
                  title: d.busy
                      ? L10n.tr('جارٍ المزامنة…', 'Syncing…')
                      : L10n.tr('مزامنة وحفظ الآن', 'Sync & Back up'),
                  sub: d.lastSync == null
                      ? null
                      : L10n.tr(
                          'متحفظ على Drive ${agoLabel(d.lastSync!)} · ${_formatBackupDate(d.lastSync!)}',
                          'Saved to Drive ${agoLabel(d.lastSync!)} · ${_formatBackupDate(d.lastSync!)}',
                        ),
                  onTap: d.busy ? null : () => _drive(false),
                ),
                ProSwitchRow(
                  icon: 'loop',
                  title: L10n.tr('حفظ تلقائي', 'Auto-save'),
                  sub: L10n.tr(
                    'بعد أي تغيير بدقيقتين، ومكانك ميطلعش من الجهاز',
                    'Two minutes after any change; your location never leaves the device',
                  ),
                  value: d.autoSync,
                  onChanged: d.setAutoSync,
                ),
                ProRow(
                  icon: 'download',
                  title: L10n.tr('استرجع من Drive', 'Restore from Drive'),
                  onTap: d.busy ? null : () => _drive(true),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          ProGroup(
            children: [
              ProRow(
                icon: 'folder',
                title: l.busy
                    ? L10n.tr('جارٍ تجهيز النسخة…', 'Preparing backup…')
                    : L10n.tr('حفظ نسخة على الجهاز', 'Save backup to device'),
                sub: l.lastBackup == null
                    ? null
                    : L10n.tr(
                        'آخر نسخة محلية: ${_formatBackupDate(l.lastBackup!)}',
                        'Last local backup: ${_formatBackupDate(l.lastBackup!)}',
                      ),
                onTap: l.busy ? null : _exportBackup,
              ),
              if (AutoBackup.supported)
                ProSwitchRow(
                  icon: 'cal',
                  title: L10n.tr('نسخة كل أسبوع', 'A copy every week'),
                  sub: _weeklyLine(w),
                  value: w.on,
                  onChanged: (v) => v ? w.enable() : w.disable(),
                ),
              if (w.on && OS.android)
                ProRow(
                  icon: 'folder',
                  title: L10n.tr('فولدر النسخة', 'Backup folder'),
                  value: w.lost
                      ? L10n.tr('اختار فولدر', 'Choose a folder')
                      : w.folder,
                  onTap: w.busy ? null : w.fixFolder,
                ),
              ProRow(
                icon: 'download',
                title: L10n.tr('استرجاع نسخة', 'Restore backup'),
                onTap: l.busy ? null : _importBackup,
              ),
              if (OS.android && UpdateChecker.isLegacyTrack)
                ProRow(
                  icon: 'share',
                  title: L10n.tr(
                    'انتقل إلى تطبيق أوبة الجديد',
                    'Move to the new AWBAH app',
                  ),
                  onTap: l.busy ? null : _moveToAwbah,
                ),
            ],
          ),
          if (w.on)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Text(
                L10n.tr(
                  'الملف مش متشفّر: فيه اسمك وصورتك وسجل عبادتك، ومن غير مكانك ولا إجابات محاسبة النفس. خلّيه في مكان ليك لوحدك.',
                  'The file is not encrypted. It holds your name, photo and worship record, without your location or your self-reflection answers. Keep it somewhere only you can open.',
                ),
                style: SK.t(12, c: SK.text2, h: 1.55),
              ),
            ),
          _error(
            l.error ??
                (w.failed
                    ? L10n.tr(
                        'النسخة الأسبوعية ماتكتبتش. اتأكد إن في مساحة، أو اختار فولدر تاني.',
                        'The weekly copy was not written. Check the free space, or choose another folder.',
                      )
                    : null),
          ),
        ],
      );
    },
  );

  String _weeklyLine(AutoBackup w) {
    if (w.busy) return L10n.tr('جارٍ تجهيز النسخة…', 'Preparing backup…');
    if (w.on && !w.lost && w.last != null) {
      return L10n.tr(
        'آخر نسخة: ${_formatBackupDate(w.last!)}',
        'Last copy: ${_formatBackupDate(w.last!)}',
      );
    }
    if (kIsWeb) {
      return L10n.tr(
        'هنفكّرك كل أسبوع تنزّلها بلمسة',
        'We remind you every week to download it with a tap',
      );
    }
    if (OS.ios) {
      return L10n.tr(
        'في فولدر أوبة جوه تطبيق الملفات. لو مسحت أوبة بتتمسح معاه، فانقلها لمكان تاني',
        'In AWBAH’s folder in the Files app. Deleting AWBAH deletes it too, so move a copy elsewhere',
      );
    }
    return L10n.tr(
      'ملف في فولدر تختاره، وبنسيب آخر ٤ نسخ',
      'A file in a folder you choose; the last 4 are kept',
    );
  }

  /// Leaving the account: last on the page, away from everyday taps.
  Widget _leaveSection() => ListenableBuilder(
    listenable: DriveBackup.I,
    builder: (context, _) {
      final d = DriveBackup.I;
      if (!d.linked) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: ProGroup(
          children: [
            ProRow(
              icon: 'user',
              title: L10n.tr('تبديل الحساب', 'Switch account'),
              onTap: d.busy ? null : () => _signOut(andBackIn: true),
            ),
            ProRow(
              icon: 'logout',
              title: L10n.tr('تسجيل الخروج من Google', 'Sign out of Google'),
              onTap: d.busy ? null : _signOut,
            ),
            ProRow(
              icon: 'trash',
              title: L10n.tr('مسح نسختي من Drive', 'Delete my Drive copy'),
              danger: true,
              onTap: d.busy ? null : _deleteDriveCopy,
            ),
          ],
        ),
      );
    },
  );

  Future<void> _useGoogleIdentity() async {
    await DriveBackup.I.useGoogleIdentity();
    if (!mounted) return;
    setState(() {});
    _say(
      L10n.tr(
        'اسمك وصورتك بقوا من حسابك ✓',
        'Your name and photo now come from your account ✓',
      ),
    );
  }

  /// [andBackIn]: leave this account to choose another.
  Future<void> _signOut({bool andBackIn = false}) async {
    if (!andBackIn && !await confirmSignOut(context)) return;
    await DriveBackup.I.unlink();
    if (!mounted) return;
    if (andBackIn) return _googleSignIn();
    _say(
      L10n.tr(
        'خرجنا من حسابك. سجلّك على الجهاز ده زي ما هو.',
        'You are signed out. Your data here is unchanged.',
      ),
    );
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: SK.plum,
      content: Text(text, style: SK.t(13)),
    ),
  );

  String _formatBackupDate(DateTime date) {
    final d = date.toLocal();
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _rename() async {
    final c = TextEditingController(text: Settings.I.name);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Glass(
          radius: 26,
          tint: SK.plum.withValues(alpha: 0.94),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                L10n.tr('اسمك', 'Your name'),
                style: SK.t(18.5, w: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              Glass(
                radius: 14,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  controller: c,
                  autofocus: true,
                  style: SK.t(16),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: L10n.tr('هنناديك بيه', 'We\'ll call you by it'),
                    hintStyle: SK.t(14, c: SK.text3),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: GlassButton(
                      L10n.tr('إلغاء', 'Cancel'),
                      onTap: () => Navigator.pop(ctx),
                      height: 42,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PearlButton(
                      L10n.tr('حفظ', 'Save'),
                      onTap: () => Navigator.pop(ctx, c.text.trim()),
                      height: 42,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (v != null) {
      Settings.I.name = v;
      await Settings.I.save();
      if (mounted) setState(() {});
    }
  }

  Future<void> _pickProfilePhoto() async {
    final picked = await FilePicker.pickFile(type: FileType.image);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: SK.plum,
            content: Text(
              L10n.tr('ماقدرناش نقرأ الصورة', 'Couldn\'t read the picture'),
              style: SK.t(13),
            ),
          ),
        );
      }
      return;
    }
    final ext = picked.extension ?? 'jpg';
    await LocalBackup.I.setProfilePhoto(bytes, extension: ext);
  }

  @override
  Widget build(BuildContext context) {
    final s = Settings.I;
    final top = MediaQuery.paddingOf(context).top;
    final prayedNow = s.prayedToday.values.where((v) => v).length;
    void push(Widget w) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => w),
    ).then((_) => mounted ? setState(() {}) : null);
    final hour = DateTime.now().hour;
    // T-37: AWBAH's own welcome (أَوْبَة = returning), not a clock greeting
    final greet = hour < 12
        ? L10n.tr('أهلاً برجوعك · صباحك نور', 'Welcome back · bright morning')
        : L10n.tr('أهلاً برجوعك', 'Welcome back');

    Widget ledger(
      String icon,
      String label,
      String value, {
      bool last = false,
    }) => Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: SK.sep)),
      ),
      child: Row(
        children: [
          Ico(icon, size: 15, color: SK.candle),
          const SizedBox(width: 10),
          // the label takes the room it needs, the dots what is left
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) => Row(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth - 16),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SK.t(13.5, c: SK.text2),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: CustomPaint(
                        size: const Size(double.infinity, 2),
                        painter: _Leader(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            value == uiDigits(0) ? L10n.tr('لسه', 'Not yet') : value,
            style: value == uiDigits(0)
                ? SK.t(12.5, c: SK.text3)
                : SK.t(17, w: FontWeight.w300),
          ),
        ],
      ),
    );

    Widget row(String icon, String title, String sub, VoidCallback onTap) =>
        Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 58),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    ProIcon(icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SK.t(15),
                          ),
                          if (sub.isNotEmpty)
                            Text(
                              sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SK.t(11.5, c: SK.text3),
                            ),
                        ],
                      ),
                    ),
                    Ico('fwd', size: 16, color: SK.text3),
                  ],
                ),
              ),
            ),
          ),
        );

    Widget group(List<Widget> rows) => ProGroup(children: rows);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: LivingBackground(
              image: 'assets/bg/profile.jpg',
              scroll: sc,
              orbAt: top + 70,
              orbX: 0.8, // keep the Sun / Moon clear of the centred photo
            ),
          ),
          if (!SK.isDark && !LivingBackground.isSkyDarkNow())
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        SK.bg.withValues(alpha: 0.0),
                        SK.bg.withValues(alpha: 0.65),
                        SK.bg.withValues(alpha: 0.94),
                      ],
                      stops: const [0.34, 0.48, 0.62],
                    ),
                  ),
                ),
              ),
            ),
          CustomScrollView(
            controller: sc,
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: top + 64)),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    // T-37: the photo / mark (T-74: a plain round portrait)
                    PressScale(
                      onTap: kIsWeb ? null : _photoChoices,
                      label: kIsWeb
                          ? null
                          : L10n.tr('غيّر الصورة', 'Change photo'),
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: CustomPaint(
                          foregroundPainter: _NicheRim(),
                          child: Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.none,
                            children: [
                              ClipPath(
                                clipper: _NicheClip(),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        SK.lilac.withValues(alpha: 0.30),
                                        SK.bg.withValues(alpha: 0.2),
                                      ],
                                    ),
                                  ),
                                  child: ProfileFace(
                                    size: 96,
                                    letter: SK.t(
                                      40,
                                      w: FontWeight.w200,
                                      c:
                                          SK.isDark ||
                                              LivingBackground.isSkyDarkNow()
                                          ? Tone.pearl
                                          : SK.pearl,
                                    ),
                                    empty: const AwbahMark(size: 56, glow: 0.6),
                                  ),
                                ),
                              ),
                              if (!kIsWeb)
                                PositionedDirectional(
                                  end: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: SK.lilac,
                                      border: Border.all(
                                        color: SK.bg,
                                        width: 2,
                                      ),
                                    ),
                                    child: Ico('edit', size: 13, color: SK.ink),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Builder(
                      builder: (_) {
                        final skyDark =
                            SK.isDark || LivingBackground.isSkyDarkNow();
                        final fg = skyDark ? Tone.pearl : SK.pearl;
                        final sub = skyDark ? Tone.dew : SK.text3;
                        final accent = skyDark ? Tone.mist : SK.lilac;
                        return Column(
                          children: [
                            Text(greet, style: SK.t(13, c: accent)),
                            Semantics(
                              button: true,
                              child: GestureDetector(
                                onTap: _rename,
                                // a long name (or question) shrinks to one line
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      s.name.isEmpty
                                          ? L10n.tr(
                                              'اسمك إيه؟',
                                              'What’s your name?',
                                            )
                                          : s.name,
                                      maxLines: 1,
                                      style: SK.t(
                                        28,
                                        w: FontWeight.w200,
                                        c: fg,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Transform.rotate(
                                  angle: 0.785398,
                                  child: Container(
                                    width: 4,
                                    height: 4,
                                    color: accent.withValues(alpha: 0.7),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  uiHijriLabel(
                                    DateTime.now(),
                                    adjust: s.hijriAdjust,
                                  ),
                                  style: SK.t(12, c: sub, ls: 0.3),
                                ),
                                const SizedBox(width: 8),
                                Transform.rotate(
                                  angle: 0.785398,
                                  child: Container(
                                    width: 4,
                                    height: 4,
                                    color: accent.withValues(alpha: 0.7),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // T-45: where you are and whether your record is kept safe.
                            ListenableBuilder(
                              listenable: DriveBackup.I,
                              builder: (context, _) => Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Ico('pin', size: 12, color: sub),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '${L10n.city(s.city)} · ${DriveBackup.I.linked ? L10n.tr('سجلّك متحفظ على حسابك', 'Your record is saved to your account') : L10n.tr('سجلّك على الجهاز ده بس', 'Your record is on this device only')}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SK.t(11.5, c: sub),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Sheet(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _accountSection(),
                      ProLabel(
                        L10n.tr('صلوات النهارده', 'Today’s prayers'),
                        trailing: Text(
                          // an Arabic zero reads as a dot
                          prayedNow == 0
                              ? L10n.tr('لسه', 'Not yet')
                              : L10n.tr(
                                  '${uiDigits(prayedNow)} من ${uiDigits(5)}',
                                  '$prayedNow of 5',
                                ),
                          style: SK.t(12.5, c: SK.candle),
                        ),
                      ),
                      // First visit: an invitation instead of three cold zeros.
                      if (s.totalPrayed == 0 && s.streak == 0)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [
                                SK.candle.withValues(alpha: 0.12),
                                SK.isDark
                                    ? SK.pearl.withValues(alpha: 0.03)
                                    : SK.glassTint,
                              ],
                            ),
                            border: Border.all(
                              color: SK.candle.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Ico('flame', size: 26, color: SK.candle),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      L10n.tr(
                                        'سجّلك بيبدأ من النهارده',
                                        'Start your record today',
                                      ),
                                      style: SK.t(17),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      L10n.tr(
                                        'علّم على كل صلاة تصلّيها من تحت، وأوبة هتعدّلك الأيام المتتالية من غير ما تفكّر.',
                                        'Tick each prayer you pray below, and AWBAH counts your streak for you.',
                                      ),
                                      style: SK.t(12.5, c: SK.text2, h: 1.6),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (s.totalPrayed == 0 && s.streak == 0)
                        const SizedBox(height: 14),
                      Row(
                        children: [
                          for (final p in [
                            Prayer.fajr,
                            Prayer.dhuhr,
                            Prayer.asr,
                            Prayer.maghrib,
                            Prayer.isha,
                          ])
                            Expanded(
                              child: Semantics(
                                button: true,
                                checked: s.prayedToday[p.name] ?? false,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    final done = s.prayedToday[p.name] ?? false;
                                    // A prayer can only be ticked after its time comes in.
                                    final at = PrayerEngine.today().times[p]!;
                                    if (!done &&
                                        PrayerEngine.now().isBefore(at)) {
                                      Haptics.lightImpact();
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          backgroundColor: SK.plum,
                                          content: Text(
                                            L10n.tr(
                                              'لسه وقت ${prayerNames[p]} ما دخلش',
                                              "It isn't time for ${L10n.prayer(p)} yet",
                                            ),
                                            style: SK.t(13),
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    Haptics.selectionClick();
                                    s.markPrayed(p.name, !done);
                                    setState(() {});
                                  },
                                  child: Column(
                                    children: [
                                      SkyTile(
                                        p,
                                        on: s.prayedToday[p.name] ?? false,
                                        done: s.prayedToday[p.name] ?? false,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        L10n.prayer(p),
                                        style: SK.t(11.5, c: SK.text2),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      ProLabel(L10n.tr('سجلّي', 'My record')),
                      Glass(
                        radius: 20,
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                        child: Column(
                          children: [
                            ledger(
                              'flame',
                              L10n.tr(
                                'أيام ورا بعض بالخمس',
                                'Days in a row, all five',
                              ),
                              uiDigits(s.streak),
                            ),
                            ledger(
                              'star',
                              L10n.tr(
                                'صلوات اتسجّلت من أول يوم',
                                'Prayers logged since day one',
                              ),
                              uiDigits(s.totalPrayed),
                            ),
                            ledger(
                              'quran',
                              L10n.tr('ختمات كمّلتها', 'Khatmas completed'),
                              uiDigits(khatmas),
                            ),
                            ledger(
                              'bookmark',
                              L10n.tr('آيات شايلها', 'Verses kept'),
                              uiDigits(s.ayahBookmarks.length),
                            ),
                            ledger(
                              'beads',
                              L10n.tr('حبّات المِسْبَحة', 'Beads counted'),
                              uiDigits(s.tasbihTotal),
                              last: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      group([
                        row(
                          'star',
                          L10n.tr(
                            'سجلّ العبادات والإنجازات',
                            'Worship & Achievement Log',
                          ),
                          Achievements.I.rankTitle,
                          () => push(const ActivityLogScreen()),
                        ),
                        row(
                          'loop',
                          L10n.tr(
                            'قضاء الصلوات الفائتة',
                            'Missed prayers (qada)',
                          ),
                          L10n.tr(
                            'فاضل ${s.qada.fold(0, (a, b) => a + b)}',
                            '${s.qada.fold(0, (a, b) => a + b)} left',
                          ),
                          () => push(const QadaScreen()),
                        ),
                      ]),
                      ProLabel(
                        L10n.tr('النسخ الاحتياطي والمزامنة', 'Backup & sync'),
                      ),
                      _backupSection(),
                      // T-72: every setting is behind one door now
                      const SizedBox(height: 16),
                      group([
                        row(
                          'gear',
                          L10n.tr('الإعدادات', 'Settings'),
                          L10n.tr(
                            'الصلاة · التذكيرات · الشكل · بياناتك',
                            'Prayer · reminders · look · your data',
                          ),
                          () => push(const SettingsHub()),
                        ),
                      ]),
                      _leaveSection(),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          L10n.tr(
                            'أوبة ${arabicDigitsStr(appVersion)}، من غير إعلانات، ومن غير تتبّع',
                            'AWBAH $appVersion · no ads, no tracking',
                          ),
                          style: SK.t(11, c: SK.text3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          HeaderVeil(scroll: sc),
          PositionedDirectional(
            top: top + 10,
            start: 16,
            child: PressScale(
              label: L10n.tr('رجوع', 'Back'),
              onTap: () => Navigator.pop(context),
              child: Glass(
                radius: 999,
                tint: SK.chipTint,
                padding: const EdgeInsets.all(10),
                child: const Ico('back', size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// T-37: the profile niche — a pointed mihrab outline for the photo.
Path _nichePath(Size s) => Path()..addOval(Offset.zero & s);

class _NicheClip extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _nichePath(size);
  @override
  bool shouldReclip(_NicheClip old) => false;
}

class _NicheRim extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
      _nichePath(s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = SK.candle.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(_NicheRim old) => false;
}

/// Dotted leader between a ledger label and its number.
class _Leader extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = SK.lilac.withValues(alpha: 0.35);
    for (var x = 0.0; x < s.width; x += 6) {
      canvas.drawCircle(Offset(x, s.height / 2), 0.9, p);
    }
  }

  @override
  bool shouldRepaint(_Leader old) => false;
}
