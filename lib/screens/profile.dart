import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/prayer.dart';
import '../data/settings.dart';
import '../theme.dart';
import '../widgets/ico.dart';
import '../widgets/living_bg.dart';
import 'adhan_voices.dart';
import '../data/quran.dart';
import '../services/drive_backup.dart';
import '../services/local_backup.dart';
import '../services/updates.dart';
import 'about.dart';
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
        SnackBar(content: Text(LocalBackup.I.error!, style: SK.t(13))),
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
      builder: (dialogContext) => AlertDialog(
        backgroundColor: SK.plum,
        title: Text(
          L10n.tr('الانتقال إلى أوبة', 'Move to AWBAH'),
          style: SK.t(19),
        ),
        content: Text(
          L10n.tr(
            'ننصح بحفظ نسخة محلية قبل الانتقال: التحديث داخل التطبيق القديم يحتفظ ببياناته تلقائيًا، لكن تطبيق أوبة الجديد له معرّف مختلف ولن ينقل Android بياناته الخاصة. احفظ ملف JSON في Downloads أو مجلد تختاره، ثم اختر «استرجاع نسخة» في أوبة. يمكنك متابعة الانتقال بدون نسخة.',
            'We recommend saving a local backup before moving: updates to this same legacy app keep its data, but the new AWBAH app has a different package ID and Android will not transfer private data. Save the JSON file in Downloads or another folder, then choose Restore Backup in AWBAH. You can continue without a backup.',
          ),
          style: SK.t(13.5, c: SK.text2, h: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, null),
            child: Text(
              L10n.tr('إلغاء', 'Cancel'),
              style: SK.t(13, c: SK.text3),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              L10n.tr('تابع دون نسخة', 'Continue without backup'),
              style: SK.t(12.5, c: SK.text2),
            ),
          ),
          TextButton.icon(
            icon: Ico('download', size: 15, color: SK.candle),
            onPressed: () => Navigator.pop(dialogContext, true),
            label: Text(
              L10n.tr('احفظ نسخة أولًا', 'Save backup first'),
              style: SK.t(13, c: SK.candle),
            ),
          ),
        ],
      ),
    );
    if (!mounted || saveFirst == null) return;
    if (saveFirst) {
      final saved = await LocalBackup.I.exportToDevice();
      if (!mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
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

  /// Optional: the same backup in AWBAH's private Drive folder (drive.appdata only).
  Widget _driveCard() => ListenableBuilder(
    listenable: DriveBackup.I,
    builder: (context, _) {
      final d = DriveBackup.I;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: SK.isDark ? SK.pearl.withValues(alpha: 0.03) : SK.glassTint,
          border: Border.all(color: SK.lilac.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Ico('cloud', size: 22, color: SK.lilacSoft),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    L10n.tr(
                      'نسخة على Google Drive (اختياري)',
                      'Google Drive copy (optional)',
                    ),
                    style: SK.t(16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              L10n.tr(
                'أوبة بتشوف فولدر خاص بيها بس ومخفي جوه Drive، ومش بتقدر تشوف أي ملف تاني عندك. مفيش سيرفر وسيط.',
                'AWBAH only sees its own hidden folder in your Drive — never your other files. No server in between.',
              ),
              style: SK.t(12.5, c: SK.text2, h: 1.6),
            ),
            if (d.lastSync != null) ...[
              const SizedBox(height: 6),
              Text(
                L10n.tr(
                  'آخر مزامنة: ${_formatBackupDate(d.lastSync!)}',
                  'Last sync: ${_formatBackupDate(d.lastSync!)}',
                ),
                style: SK.t(11.5, c: SK.text3),
              ),
            ],
            if (d.error != null) ...[
              const SizedBox(height: 5),
              Text(d.error!, style: SK.t(11.5, c: SK.danger)),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: PearlButton(
                    d.busy
                        ? L10n.tr('لحظة…', 'Please wait…')
                        : L10n.tr('احفظ على Drive', 'Back up to Drive'),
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
            if (d.linked)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: d.busy ? null : d.unlink,
                  child: Text(
                    L10n.tr('افصل حساب Google', 'Unlink Google account'),
                    style: SK.t(12, c: SK.text3),
                  ),
                ),
              ),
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
      builder: (ctx) => AlertDialog(
        backgroundColor: SK.plum,
        title: Text('اسمك', style: SK.t(18)),
        content: TextField(
          controller: c,
          autofocus: true,
          style: SK.t(16),
          decoration: InputDecoration(
            hintText: 'هنناديك بيه',
            hintStyle: SK.t(14, c: SK.text3),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: Text('حفظ', style: SK.t(15, c: SK.lilac)),
          ),
        ],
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
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ماقدرناش نقرأ الصورة', style: SK.t(13))),
        );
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
    final greet = hour < 12
        ? 'صباح الخير'
        : (hour < 18 ? 'نهارك سعيد' : 'مساء النور');

    Widget stat(String value, String label, String icon) => Expanded(
      child: Glass(
        radius: 22,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Ico(icon, size: 20, color: SK.candle),
            const SizedBox(height: 6),
            Text(value, style: SK.t(24, w: FontWeight.w300)),
            Text(
              label,
              textAlign: TextAlign.center,
              style: SK.t(11, c: SK.text3),
            ),
          ],
        ),
      ),
    );

    Widget row(String icon, String title, String sub, VoidCallback onTap) =>
        InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 58,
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
                      Text(title, style: SK.t(15)),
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
            ),
          ),
          if (!SK.isDark)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        SK.bg.withValues(alpha: 0.0),
                        SK.bg.withValues(alpha: 0.72),
                        SK.bg.withValues(alpha: 0.96),
                      ],
                      stops: const [0.06, 0.20, 0.34],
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
                    // avatar: the mark inside a glowing lens
                    GestureDetector(
                      onTap: _pickProfilePhoto,
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SK.lilac.withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                          gradient: RadialGradient(
                            colors: [
                              SK.lilac.withValues(alpha: 0.32),
                              SK.bg.withValues(alpha: 0.14),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: SK.candle.withValues(alpha: 0.18),
                              blurRadius: 40,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: LocalBackup.I.profilePhoto != null
                            ? ClipOval(
                                child:
                                    LocalBackup.I.profilePhoto!.startsWith('/')
                                    ? Image.file(
                                        File(LocalBackup.I.profilePhoto!),
                                        width: 100,
                                        height: 100,
                                        fit: BoxFit.cover,
                                      )
                                    : Image.asset(
                                        'assets/brand/logo.png',
                                        width: 74,
                                      ),
                              )
                            : s.name.isEmpty
                            ? ShaderMask(
                                blendMode: BlendMode.srcIn,
                                shaderCallback: (r) => LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [SK.pearl, SK.lilac],
                                ).createShader(r),
                                child: Image.asset(
                                  'assets/brand/logo.png',
                                  width: 74,
                                ),
                              )
                            : Text(
                                s.name.characters.first,
                                style: SK.t(42, w: FontWeight.w200),
                              ),
                      ),
                    ),
                    Text(
                      'اضغط على الصورة لتغييرها',
                      style: SK.t(10.5, c: SK.text3),
                    ),
                    const SizedBox(height: 12),
                    Text(greet, style: SK.t(13, c: SK.lilac)),
                    GestureDetector(
                      onTap: _rename,
                      child: Text(
                        s.name.isEmpty ? 'اكتب اسمك' : s.name,
                        style: SK.t(28, w: FontWeight.w200),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Ico('pin', size: 14, color: SK.text3),
                        const SizedBox(width: 4),
                        Text(
                          '${s.city} · البيانات محفوظة على الجهاز',
                          style: SK.t(12, c: SK.text3),
                        ),
                      ],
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
                        Row(
                          children: [
                            stat(
                              '${s.streak}',
                              L10n.tr(
                                'يوم متتالي\nبالخمس صلوات',
                                'day streak\nall five prayers',
                              ),
                              'flame',
                            ),
                            const SizedBox(width: 8),
                            stat(
                              '$prayedNow/5',
                              L10n.tr('صلوات\nالنهارده', 'prayers\ntoday'),
                              'check',
                            ),
                            const SizedBox(width: 8),
                            stat(
                              '${s.totalPrayed}',
                              L10n.tr(
                                'صلاة سجّلتها\nمن البداية',
                                'prayers logged\nsince the start',
                              ),
                              'star',
                            ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      // today's five, as a calm row of lights
                      Glass(
                        radius: 22,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            for (final p in [
                              Prayer.fajr,
                              Prayer.dhuhr,
                              Prayer.asr,
                              Prayer.maghrib,
                              Prayer.isha,
                            ])
                              GestureDetector(
                                onTap: () {
                                  final done = s.prayedToday[p.name] ?? false;
                                  // A prayer can only be ticked after its time comes in.
                                  final at = PrayerEngine.today().times[p]!;
                                  if (!done &&
                                      PrayerEngine.now().isBefore(at)) {
                                    Haptics.lightImpact();
                                    ScaffoldMessenger.of(context).showSnackBar(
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
                                    AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: (s.prayedToday[p.name] ?? false)
                                            ? SK.candle.withValues(alpha: 0.9)
                                            : SK.surfaceSoft,
                                        border: Border.all(
                                          color:
                                              (s.prayedToday[p.name] ?? false)
                                              ? SK.candle
                                              : SK.subtleBorder,
                                        ),
                                        boxShadow:
                                            (s.prayedToday[p.name] ?? false)
                                            ? [
                                                BoxShadow(
                                                  color: SK.candle.withValues(
                                                    alpha: 0.5,
                                                  ),
                                                  blurRadius: 14,
                                                ),
                                              ]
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
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          stat(
                            arabicDigits(khatmas),
                            L10n.tr('ختمة\nخلّصتها', 'Khatmas\ncompleted'),
                            'quran',
                          ),
                          const SizedBox(width: 8),
                          stat(
                            arabicDigits(s.ayahBookmarks.length),
                            L10n.tr('آية\nمحفوظة', 'saved\nverses'),
                            'bookmark',
                          ),
                          const SizedBox(width: 8),
                          stat(
                            arabicDigits(s.tasbihTotal),
                            L10n.tr('تسبيحة\nفي السبحة', 'tasbih\ncount'),
                            'beads',
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                        child: Text(
                          L10n.tr('النسخة المحلية', 'Local backup'),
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
                          L10n.tr('إعداداتك', 'Your settings'),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ),
                      group([
                        row(
                          'sound',
                          L10n.tr('صوت الأذان', 'Adhan voice'),
                          s.voicesSummary,
                          () => push(const AdhanVoicesScreen()),
                        ),
                        row(
                          'bell',
                          L10n.tr(
                            'الأذان والإقامة والتنبيهات',
                            'Adhan, iqama & reminders',
                          ),
                          '',
                          () => push(const AlertsSettings()),
                        ),
                        row(
                          'sliders',
                          L10n.tr(
                            'طريقة الحساب ودقة المواقيت',
                            'Calculation method & accuracy',
                          ),
                          methods[s.method] ?? '',
                          () => push(const CalcSettings()),
                        ),
                        row(
                          'pin',
                          L10n.tr('الموقع', 'Location'),
                          s.city,
                          () => push(const LocationSettings()),
                        ),
                      ]),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 16, 8, 6),
                        child: Text(
                          L10n.tr('أكتر', 'More'),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ),
                      group([
                        row(
                          'loop',
                          L10n.tr('قضاء الصلوات', 'Missed prayers (qada)'),
                          L10n.tr(
                            'فاضل ${s.qada.fold(0, (a, b) => a + b)}',
                            '${s.qada.fold(0, (a, b) => a + b)} left',
                          ),
                          () => push(const QadaScreen()),
                        ),
                        row(
                          'share',
                          L10n.tr('شارك أوبة', 'Share AWBAH'),
                          L10n.tr(
                            'الدال على الخير كفاعله',
                            'Guiding to good is like doing it',
                          ),
                          shareApp,
                        ),
                        row(
                          'info',
                          L10n.tr('عن أوبة', 'About AWBAH'),
                          L10n.tr(
                            'المطوّر، والتواصل، والمصادر',
                            'Developer, contact & sources',
                          ),
                          () => push(const AboutScreen()),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          L10n.tr(
                            'أوبة ${arabicDigitsStr(appVersion)} · من غير إعلانات، ومن غير تتبّع',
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
