import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../theme.dart';
import '../widgets/account_dialogs.dart';
import '../widgets/google_badge.dart';
import '../widgets/header_veil.dart';
import '../widgets/motion.dart';
import '../widgets/logo.dart';
import '../widgets/mihrab_frame.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import 'adhan_voices.dart';
import '../data/quran.dart';
import '../services/achievements.dart';
import '../services/drive_backup.dart';
import '../services/local_backup.dart';
import '../services/updates.dart';
import 'about.dart';
import 'achievements_screen.dart';
import 'customize.dart';
import 'features.dart';
import 'more.dart';
import 'settings_screen.dart';
import '../services/haptics.dart';
import '../services/os.dart';

/// Profile: who you are, your streak and your week, and the doors to your settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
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
    if (DriveBackup.available) DriveBackup.I.init();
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
                  LilacGlass(
                    radius: 12,
                    padding: const EdgeInsets.all(8),
                    child: Ico('download', size: 18, color: SK.candle),
                  ),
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
              : (d.error ?? L10n.tr('ماقدرناش نمسح النسخة.', 'Could not delete the copy.')),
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

  /// Real Google Sign-In & Drive appDataFolder sync card.
  Widget _driveCard() => ListenableBuilder(
    listenable: DriveBackup.I,
    builder: (context, _) {
      final d = DriveBackup.I;
      final signedIn = d.linked;
      final nameOrEmail = d.displayAccount;
      final email = d.accountEmail ?? '';
      final initial = nameOrEmail.isNotEmpty
          ? nameOrEmail.characters.first.toUpperCase()
          : 'G';
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: SK.isDark ? SK.pearl.withValues(alpha: 0.04) : SK.glassTint,
          border: Border.all(
            color: signedIn
                ? SK.candle.withValues(alpha: 0.45)
                : SK.lilac.withValues(alpha: 0.34),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!signedIn) ...[
              Row(
                children: [
                  const GoogleBadge(size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      L10n.tr(
                        'حساب Google والمزامنة',
                        'Google account & sync',
                      ),
                      style: SK.t(16, w: FontWeight.w500),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: SK.lilac.withValues(alpha: 0.14),
                    ),
                    child: Text(
                      L10n.tr('اختياري', 'Optional'),
                      style: SK.t(10.5, c: SK.lilacSoft),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                L10n.tr(
                  'سجّل دخولك بحساب Google عشان تحفظ سجلّك ووردك وأذكارك في فولدر خاص ومخفي جوه Drive وتسترجعهم على أي جهاز.',
                  'Sign in with Google to sync your prayer log, wird, and adhkar inside AWBAH’s private Drive folder.',
                ),
                style: SK.t(12.5, c: SK.text2, h: 1.55),
              ),
              if (d.error != null) ...[
                const SizedBox(height: 8),
                Text(d.error!, style: SK.t(11.5, c: SK.danger, h: 1.45)),
              ],
              const SizedBox(height: 14),
              PressScale(
                onTap: d.busy ? null : _googleSignIn,
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: SK.isDark
                        ? SK.pearl.withValues(alpha: 0.08)
                        : SK.surfaceSoft,
                    border: Border.all(color: SK.lilac.withValues(alpha: 0.42)),
                  ),
                  child: Row(
                    children: [
                      const GoogleBadge(size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          d.busy
                              ? L10n.tr(
                                  'جارٍ الاتصال بـ Google…',
                                  'Signing in with Google…',
                                )
                              : L10n.tr(
                                  'تسجيل الدخول بحساب Google',
                                  'Sign in with Google',
                                ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SK.t(14, w: FontWeight.w500, c: SK.pearl),
                        ),
                      ),
                      if (d.busy)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 1.8),
                        )
                      else
                        Ico('fwd', size: 15, color: SK.text3),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: d.busy ? null : () => _drive(true),
                  child: Text(
                    L10n.tr('استرجاع نسخة من Drive', 'Restore from Drive'),
                    style: SK.t(12, c: SK.lilacSoft),
                  ),
                ),
              ),
            ] else ...[
              Row(
                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: SK.candle.withValues(alpha: 0.18),
                                      border: Border.all(
                                        color: SK.candle.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    clipBehavior: Clip.antiAlias,
                                    child: (d.accountPhotoUrl ?? '').isNotEmpty
                                        ? Image.network(
                                            d.accountPhotoUrl!,
                                            width: 38,
                                            height: 38,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                nameOrEmail.isEmpty
                                                ? const GoogleBadge(size: 18)
                                                : Text(
                                                    initial,
                                                    style: SK.t(
                                                      16,
                                                      w: FontWeight.w600,
                                                      c: SK.candle,
                                                    ),
                                                  ),
                                          )
                                        : nameOrEmail.isEmpty
                                        ? const GoogleBadge(size: 18)
                                        : Text(
                                            initial,
                                            style: SK.t(
                                              16,
                                              w: FontWeight.w600,
                                              c: SK.candle,
                                            ),
                                          ),
                                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nameOrEmail.isNotEmpty
                              ? nameOrEmail
                              : L10n.tr('حساب Google مرتبط', 'Google connected'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SK.t(15, w: FontWeight.w600),
                        ),
                        if (email.isNotEmpty && email != nameOrEmail)
                          Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SK.t(11.5, c: SK.text2),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: SK.candle.withValues(alpha: 0.16),
                    ),
                    child: Text(
                      L10n.tr('متصل ✓', 'Connected ✓'),
                      style: SK.t(11, w: FontWeight.w600, c: SK.candle),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                d.busy
                    ? L10n.tr('بنحفظ على Drive…', 'Saving to Drive…')
                    : d.lastSync != null
                    ? L10n.tr(
                        'متحفظ على Drive ${agoLabel(d.lastSync!)} · ${_formatBackupDate(d.lastSync!)}',
                        'Saved to Drive ${agoLabel(d.lastSync!)} · ${_formatBackupDate(d.lastSync!)}',
                      )
                    : L10n.tr(
                        'فولدر أوبة الخاص على Drive جاهز للمزامنة في أي وقت.',
                        'AWBAH’s private Drive folder is ready whenever you want to sync.',
                      ),
                style: SK.t(11.5, c: SK.text3),
              ),
              if (d.error != null) ...[
                const SizedBox(height: 6),
                Text(d.error!, style: SK.t(11.5, c: SK.danger, h: 1.45)),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: PearlButton(
                      d.busy
                          ? L10n.tr('جارٍ المزامنة…', 'Syncing…')
                          : L10n.tr('مزامنة وحفظ الآن', 'Sync & Back up'),
                      onTap: d.busy ? null : () => _drive(false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton(
                      onPressed: d.busy ? null : () => _drive(true),
                      child: Text(
                        L10n.tr('استرجع من Drive', 'Restore from Drive'),
                        textAlign: TextAlign.center,
                        style: SK.t(12.5, c: SK.lilacSoft),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          L10n.tr('حفظ تلقائي', 'Auto-save'),
                          style: SK.t(13.5),
                        ),
                        Text(
                          L10n.tr(
                            'بعد أي تغيير بدقيقتين، ومكانك ميطلعش من الجهاز',
                            'Two minutes after any change; your location never leaves the device',
                          ),
                          style: SK.t(11, c: SK.text3, h: 1.4),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: d.autoSync,
                    onChanged: (v) {
                      Haptics.selectionClick();
                      d.setAutoSync(v);
                    },
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: d.busy ? null : d.unlink,
                    child: Text(
                      L10n.tr('تسجيل الخروج من Google', 'Sign out of Google'),
                      style: SK.t(12, c: SK.text3),
                    ),
                  ),
                  TextButton(
                    onPressed: d.busy ? null : _deleteDriveCopy,
                    child: Text(
                      L10n.tr('مسح نسختي من Drive', 'Delete my Drive copy'),
                      style: SK.t(12, c: SK.danger),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    },
  );

  Widget _localBackupCard() => ListenableBuilder(
    listenable: LocalBackup.I,
    builder: (context, _) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            SK.lilac.withValues(alpha: 0.14),
            SK.isDark ? SK.pearl.withValues(alpha: 0.03) : SK.glassTint,
          ],
        ),
        border: Border.all(color: SK.lilac.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Ico('lock', size: 22, color: SK.lilacSoft),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  L10n.tr(
                    'بياناتك على جهازك',
                    'Your data stays on this device',
                  ),
                  style: SK.t(17),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            L10n.tr(
              'يحفظ التطبيق سجلّك محليًا. للتنقل من النسخة القديمة للتطبيق الجديد، احفظ ملف نسخة في Downloads أو مجلد تختاره ثم استرجعه في أوبة.',
              'Your app data is stored locally. To move from the legacy app to AWBAH, save a backup in Downloads or another folder, then restore it in AWBAH.',
            ),
            style: SK.t(12.5, c: SK.text2, h: 1.6),
          ),
          const SizedBox(height: 8),
          Text(
            LocalBackup.I.busy
                ? L10n.tr('جارٍ تجهيز النسخة…', 'Preparing backup…')
                : LocalBackup.I.lastBackup == null
                ? L10n.tr(
                    'البيانات الحالية تبقى على الجهاز عند تحديث التطبيق نفسه.',
                    'Updates to this same app preserve its local data.',
                  )
                : L10n.tr(
                    'آخر نسخة محلية: ${_formatBackupDate(LocalBackup.I.lastBackup!)}',
                    'Last local backup: ${_formatBackupDate(LocalBackup.I.lastBackup!)}',
                  ),
            style: SK.t(11.5, c: SK.text3),
          ),
          if (LocalBackup.I.error != null) ...[
            const SizedBox(height: 5),
            Text(LocalBackup.I.error!, style: SK.t(11.5, c: SK.danger)),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PearlButton(
                  LocalBackup.I.busy
                      ? L10n.tr('لحظة…', 'Please wait…')
                      : L10n.tr('حفظ نسخة على الجهاز', 'Save backup to device'),
                  onTap: LocalBackup.I.busy ? null : _exportBackup,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextButton.icon(
                  onPressed: LocalBackup.I.busy ? null : _importBackup,
                  icon: Ico('download', size: 15, color: SK.lilacSoft),
                  label: Text(
                    L10n.tr('استرجاع نسخة', 'Restore backup'),
                    textAlign: TextAlign.center,
                    style: SK.t(12.5, c: SK.lilacSoft),
                  ),
                ),
              ),
            ],
          ),
          if (OS.android && UpdateChecker.isLegacyTrack) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: LocalBackup.I.busy ? null : _moveToAwbah,
                icon: Ico('download', size: 15, color: SK.lilacSoft),
                label: Text(
                  L10n.tr(
                    'انتقل إلى تطبيق أوبة الجديد',
                    'Move to the new AWBAH app',
                  ),
                  style: SK.t(12.5, c: SK.lilacSoft),
                ),
              ),
            ),
          ],
        ],
      ),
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
      setState(() {});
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
    ).then((_) => setState(() {}));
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
          Flexible(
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
        InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  LilacGlass(
                    radius: 12,
                    padding: const EdgeInsets.all(8),
                    child: Ico(icon, size: 17, color: SK.lilacSoft),
                  ),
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
        );

    Widget group(List<Widget> rows) => Glass(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              decoration: BoxDecoration(
                border: i < rows.length - 1
                    ? Border(bottom: BorderSide(color: SK.sep))
                    : null,
              ),
              child: rows[i],
            ),
        ],
      ),
    );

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
                    // T-37: the photo / mark sits in a mihrab niche, not a lens
                    GestureDetector(
                      onTap: _pickProfilePhoto,
                      child: SizedBox(
                        width: 96,
                        height: 118,
                        child: CustomPaint(
                          foregroundPainter: _NicheRim(),
                          child: ClipPath(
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
                              child: Center(
                                child:
                                    LocalBackup.I.profilePhoto != null &&
                                        LocalBackup.I.profilePhoto!.startsWith(
                                          '/',
                                        )
                                    ? Image.file(
                                        File(LocalBackup.I.profilePhoto!),
                                        width: 96,
                                        height: 118,
                                        fit: BoxFit.cover,
                                      )
                                    : (DriveBackup.I.accountPhotoUrl ?? '')
                                          .isNotEmpty
                                    ? Image.network(
                                        DriveBackup.I.accountPhotoUrl!,
                                        width: 96,
                                        height: 118,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            const Padding(
                                              padding: EdgeInsets.only(top: 14),
                                              child: AwbahMark(
                                                size: 56,
                                                glow: 0.6,
                                              ),
                                            ),
                                      )
                                    : s.name.isEmpty ||
                                          LocalBackup.I.profilePhoto != null
                                    ? const Padding(
                                        padding: EdgeInsets.only(top: 14),
                                        child: AwbahMark(size: 56, glow: 0.6),
                                      )
                                    : Padding(
                                        padding: const EdgeInsets.only(top: 14),
                                        child: Text(
                                          s.name.characters.first,
                                          style: SK.t(
                                            40,
                                            w: FontWeight.w200,
                                            c: SK.isDark ||
                                                    LivingBackground.isSkyDarkNow()
                                                ? const Color(0xFFF2F5F5)
                                                : SK.pearl,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Builder(
                      builder: (_) {
                        final skyDark =
                            SK.isDark || LivingBackground.isSkyDarkNow();
                        final fg = skyDark ? const Color(0xFFF2F5F5) : SK.pearl;
                        final sub = skyDark
                            ? const Color(0xFFC2CECE)
                            : SK.text3;
                        final accent = skyDark
                            ? const Color(0xFFAEC0C0)
                            : SK.lilac;
                        return Column(
                          children: [
                            Text(
                              L10n.tr(
                                'لمسة على الصورة تغيّرها',
                                'Touch the picture to change it',
                              ),
                              style: SK.t(10.5, c: sub),
                            ),
                            const SizedBox(height: 12),
                            Text(greet, style: SK.t(13, c: accent)),
                            GestureDetector(
                              onTap: _rename,
                              child: Text(
                                s.name.isEmpty
                                    ? L10n.tr('اسمك إيه؟', 'What’s your name?')
                                    : s.name,
                                style: SK.t(28, w: FontWeight.w200, c: fg),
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
                                        'ابدأ سجلّك النهارده',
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
                        )
                      else
                        const SizedBox.shrink(),
                      const SizedBox(height: 14),
                      // T-37 «سجلّك»: today's five as arches (fill = prayed)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            Text(
                              L10n.tr('صلوات النهارده', 'Today’s prayers'),
                              style: SK.t(13, w: FontWeight.w600),
                            ),
                            const Spacer(),
                            Text(
                              L10n.tr(
                                '${uiDigits(prayedNow)} من ${uiDigits(5)}',
                                '$prayedNow of 5',
                              ),
                              style: SK.t(12.5, c: SK.candle),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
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
                                label: L10n.prayer(p),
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
                                      SizedBox(
                                        width: 46,
                                        height: 64,
                                        child: CustomPaint(
                                          painter: NicheMark(
                                            (s.prayedToday[p.name] ?? false)
                                                ? 1
                                                : 0,
                                          ),
                                          child:
                                              (s.prayedToday[p.name] ?? false)
                                              ? Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        top: 22,
                                                      ),
                                                  child: Center(
                                                    child: Ico(
                                                      'check',
                                                      size: 16,
                                                      color: SK.ink,
                                                    ),
                                                  ),
                                                )
                                              : null,
                                        ),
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
                      const SizedBox(height: 16),
                      // the ledger: dotted leaders instead of a stats grid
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
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 14, 8, 6),
                        child: Text(
                          L10n.tr(
                            'سجلّ العبادات والفوائت',
                            'Worship log & missed prayers',
                          ),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ),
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
                          L10n.tr('قضاء الصلوات الفائتة', 'Missed prayers (qada)'),
                          L10n.tr(
                            'فاضل ${s.qada.fold(0, (a, b) => a + b)}',
                            '${s.qada.fold(0, (a, b) => a + b)} left',
                          ),
                          () => push(const QadaScreen()),
                        ),
                      ]),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                        child: Text(
                          L10n.tr(
                            'النسخ الاحتياطي والمزامنة',
                            'Backup & sync',
                          ),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ),
                      _localBackupCard(),
                      if (DriveBackup.available) ...[
                        const SizedBox(height: 10),
                        _driveCard(),
                      ],
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                        child: Text(
                          L10n.tr(
                            'الصلاة والأذان والمواقيت',
                            'Prayer, adhan & location',
                          ),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ),
                      group([
                        row(
                          'bell',
                          L10n.tr('التنبيهات والأذكار ونسمة ذكر', 'Prayer & dhikr alerts'),
                          L10n.tr(
                            'الأذان · الإقامة · الأذكار · تشخيص الوصول',
                            'Adhan · iqama · adhkar · delivery',
                          ),
                          () => push(const AlertsSettings()),
                        ),
                        row(
                          'sound',
                          L10n.tr('أصوات المؤذنين والنغمات', 'Muezzin voices & tones'),
                          s.voicesSummary,
                          () => push(const AdhanVoicesScreen()),
                        ),
                        row(
                          'sliders',
                          L10n.tr('طريقة الحساب والمواقيت', 'Calculation method & offsets'),
                          methods[s.method] ?? '',
                          () => push(const CalcSettings()),
                        ),
                        row(
                          'pin',
                          L10n.tr('المدينة والموقع والإحداثيات', 'City, location & coordinates'),
                          L10n.city(s.city),
                          () => push(const LocationSettings()),
                        ),
                      ]),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                        child: Text(
                          L10n.tr(
                            'المظهر والخشوع وعن التطبيق',
                            'Appearance, Khushoo & about',
                          ),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ),
                      group([
                        row(
                          'khushoo',
                          L10n.tr('تخصيص الواجهة والخشوع والخطوط', 'Look, Khushoo & typography'),
                          L10n.tr(
                            'الألوان · السماء · الخشوع التلقائي · الويدجتس',
                            'Colors · sky · auto-Khushoo · widgets',
                          ),
                          () => push(const CustomizeScreen()),
                        ),
                        row(
                          'share',
                          L10n.tr('مشاركة أوبة', 'Share AWBAH'),
                          L10n.tr(
                            'الدال على الخير كفاعله',
                            'Guiding to good is like doing it',
                          ),
                          shareApp,
                        ),
                        row(
                          'info',
                          L10n.tr('عن أوبة والمصادر والتحديثات', 'About AWBAH, sources & updates'),
                          L10n.tr(
                            'المطوّر، والتواصل، والمصادر العلمية',
                            'Developer, contact & sources',
                          ),
                          () => push(const AboutScreen()),
                        ),
                      ]),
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
          Positioned(
            top: top + 10,
            right: 16,
            child: GestureDetector(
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
Path _nichePath(Size s) {
  final w = s.width, h = s.height;
  return Path()
    ..moveTo(0, h)
    ..lineTo(0, h * 0.40)
    ..cubicTo(0, h * 0.14, w * 0.34, h * 0.05, w / 2, 0)
    ..cubicTo(w * 0.66, h * 0.05, w, h * 0.14, w, h * 0.40)
    ..lineTo(w, h)
    ..close();
}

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
    canvas.drawLine(
      Offset(-10, s.height),
      Offset(s.width + 10, s.height),
      Paint()
        ..strokeWidth = 1
        ..color = SK.lilac.withValues(alpha: 0.45),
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
