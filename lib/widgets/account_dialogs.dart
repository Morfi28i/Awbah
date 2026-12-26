import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../theme.dart';
import 'pro_list.dart';

/// T-45: the account dialogs (inspired by Sakina's flow, drawn in AWBAH's glass).

/// «How long ago», short and calm.
String agoLabel(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 2) return L10n.tr('دلوقتي', 'just now');
  if (d.inHours < 1) {
    return L10n.tr('من ${d.inMinutes} دقيقة', '${d.inMinutes} min ago');
  }
  if (d.inDays < 1) {
    return L10n.tr('من ${d.inHours} ساعة', '${d.inHours} h ago');
  }
  return L10n.tr('من ${d.inDays} يوم', '${d.inDays} d ago');
}

Future<bool?> _glassChoice(
  BuildContext context, {
  required String icon,
  required Color iconColor,
  required String title,
  required String body,
  required String yes,
  required String no,
  bool danger = false,
}) => showDialog<bool>(
  context: context,
  barrierDismissible: false,
  builder: (ctx) => Dialog(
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
              ProIcon(icon),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: SK.t(18.5, w: FontWeight.w500)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(body, style: SK.t(13.5, c: SK.text2, h: 1.6)),
          const SizedBox(height: 16),
          if (danger)
            GlassButton(yes, onTap: () => Navigator.pop(ctx, true), height: 44)
          else
            PearlButton(yes, onTap: () => Navigator.pop(ctx, true), height: 44),
          const SizedBox(height: 8),
          if (danger)
            PearlButton(no, onTap: () => Navigator.pop(ctx, false), height: 42)
          else
            GlassButton(no, onTap: () => Navigator.pop(ctx, false), height: 42),
        ],
      ),
    ),
  ),
);

/// Asked after Google sign-in when a Drive copy already exists. True = restore it.
Future<bool> askRestoreFromDrive(
  BuildContext context,
  DateTime? savedAt,
) async {
  if (!context.mounted) return false;
  final when = savedAt == null
      ? ''
      : L10n.tr(
          ' (اتحفظت ${agoLabel(savedAt)})',
          ' (saved ${agoLabel(savedAt)})',
        );
  final r = await _glassChoice(
    context,
    icon: 'download',
    iconColor: SK.candle,
    title: L10n.tr('لقينا سجلّك', 'We found your record'),
    body: L10n.tr(
      'فيه نسخة من أوبة على حسابك$when: صلواتك، وسلسلتك، والختمة، ومكان ما وقفت، والآيات المحفوظة والإعدادات. نرجّعها على الجهاز ده؟\nلو خلّيت اللي هنا، النسخة اللي على حسابك هتتبدل ببيانات الجهاز ده. مكانك ومواقيتك بيفضلوا بتوع الجهاز ده في الحالتين.',
      'There is an AWBAH copy on your account$when: your prayers, streak, khatma, reading place, saved ayat and settings. Bring it to this device?\nIf you keep what is here, the copy on your account is replaced with this device\'s data. Your location stays this device\'s either way.',
    ),
    yes: L10n.tr('رجّعها', 'Restore it'),
    no: L10n.tr('سيب اللي على الموبايل', 'Keep what\'s here'),
  );
  return r == true;
}

/// Confirms signing out of Google.
Future<bool> confirmSignOut(BuildContext context) async {
  final r = await _glassChoice(
    context,
    icon: 'logout',
    iconColor: SK.lilac,
    title: L10n.tr('تسجيل الخروج من Google؟', 'Sign out of Google?'),
    body: L10n.tr(
      'سجلّك هيفضل على الجهاز ده زي ما هو، ونسختك على Drive هتفضل موجودة. الحفظ التلقائي بس هيقف لحد ما تدخل تاني.',
      'Your record stays on this device and your Drive copy stays too. Only auto-save stops until you sign in again.',
    ),
    yes: L10n.tr('تسجيل الخروج', 'Sign out'),
    no: L10n.tr('إلغاء', 'Cancel'),
  );
  return r == true;
}

/// Confirms deleting AWBAH's copy from Drive.
Future<bool> confirmDeleteDriveCopy(BuildContext context) async {
  final r = await _glassChoice(
    context,
    icon: 'trash',
    iconColor: SK.danger,
    title: L10n.tr('نمسح نسختك من Drive؟', 'Delete your Drive copy?'),
    body: L10n.tr(
      'هنمسح نسخة أوبة من فولدرها الخاص على Drive ونخرج من حساب Google على الجهاز ده، ومينفعش نرجّعها. سجلّك اللي على الجهاز ده هيفضل زي ما هو.',
      'We\'ll delete AWBAH\'s copy from its private Drive folder and sign out of Google on this device. This can\'t be undone. Your data on this device stays as it is.',
    ),
    yes: L10n.tr('امسح النسخة', 'Delete the copy'),
    no: L10n.tr('لا، سيبها', 'No, keep it'),
    danger: true,
  );
  return r == true;
}
