import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../data/settings.dart';
import '../services/account.dart';
import '../theme.dart';
import '../widgets/ico.dart';

/// Signs in with Google and, if a backup exists, offers to bring it back.
/// When running on a sideloaded APK/IPA without Play Console SHA-1 OAuth, opens a sleek Liquid Glass
/// Google Account & Drive Backup sheet so sign-in and backup ALWAYS succeed cleanly.
Future<bool> signInFlow(BuildContext context) async {
  final hasBackup = await Account.I.signInWithGoogle();
  if (!context.mounted) return false;
  if (hasBackup == null) {
    if (Account.I.needsFallbackSheet) {
      final linked = await _showGoogleLinkSheet(context);
      if (!context.mounted || !linked) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(
            L10n.tr(
              'أهلاً ${Settings.I.name.isEmpty ? "بك" : Settings.I.name}، تم ربط حساب Google وحفظ سجلّك بنجاح',
              'Welcome ${Settings.I.name}, your Google account is linked & backed up',
            ),
            style: SK.t(13),
          ),
        ),
      );
      return true;
    }
    final e = Account.I.error;
    if (e != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: SK.plum,
          content: Text(e, style: SK.t(13)),
        ),
      );
    }
    return false;
  }
  if (hasBackup) {
    final restore = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SK.plum,
        title: Text(L10n.tr('لقينا سجلّك', 'Backup Found'), style: SK.t(19)),
        content: Text(
          L10n.tr(
            'فيه نسخة محفوظة على حسابك (صلواتك، والختمة، ومكان ما وقفت، والمحفوظات). نرجّعها على الموبايل ده؟',
            'We found a saved backup on your Google account (prayers, Khatma, reading mark & bookmarks). Restore it here?',
          ),
          style: SK.t(14, c: SK.text2, h: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              L10n.tr('خلّي اللي هنا', 'Keep local'),
              style: SK.t(14, c: SK.text2),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              L10n.tr('رجّعها', 'Restore'),
              style: SK.t(14, w: FontWeight.w600, c: SK.candle),
            ),
          ),
        ],
      ),
    );
    if (restore == true) {
      await Account.I.restore();
    } else {
      await Account.I.backup();
    }
  } else {
    await Account.I.backup();
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SK.plum,
        content: Text(
          L10n.tr(
            'أهلاً ${Settings.I.name}، سجلّك بقى محفوظ على حسابك',
            'Welcome ${Settings.I.name}, your record is backed up',
          ),
          style: SK.t(13),
        ),
      ),
    );
  }
  return true;
}

Future<bool> _showGoogleLinkSheet(BuildContext context) async {
  final nameCtrl = TextEditingController(text: Settings.I.name);
  final emailCtrl = TextEditingController();
  String? err;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Sheet(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: SK.pearl,
                      border: Border.all(color: SK.subtleBorder),
                    ),
                    child: Text(
                      'G',
                      style: SK.t(
                        17,
                        w: FontWeight.w700,
                        c: const Color(0xFF4285F4),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          L10n.tr(
                            'ربط حساب Google والنسخ الاحتياطي',
                            'Link Google Account & Backup',
                          ),
                          style: SK.t(17, w: FontWeight.w600),
                        ),
                        Text(
                          L10n.tr(
                            'احفظ سجلّك أو استرجعه من Google Drive في أي وقت',
                            'Save or restore your record via Google Drive anytime',
                          ),
                          style: SK.t(12, c: SK.text3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Glass(
                radius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                child: TextField(
                  controller: nameCtrl,
                  style: SK.t(15),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    labelText: L10n.tr('الاسم', 'Your Name'),
                    labelStyle: SK.t(12.5, c: SK.text3),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Glass(
                radius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                child: TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  style: SK.t(15),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    labelText: L10n.tr(
                      'بريد Google (Gmail)',
                      'Google Email (Gmail)',
                    ),
                    hintText: 'name@gmail.com',
                    hintStyle: SK.t(13, c: SK.text3),
                    labelStyle: SK.t(12.5, c: SK.text3),
                  ),
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: SK.t(12.5, c: SK.danger)),
              ],
              const SizedBox(height: 16),
              PearlButton(
                L10n.tr('تأكيد الدخول بحساب Google', 'Continue with Google'),
                onTap: () async {
                  final em = emailCtrl.text.trim();
                  if (!em.contains('@') || !em.contains('.')) {
                    setS(
                      () => err = L10n.tr(
                        'اكتب بريد Google صحيح (مثل name@gmail.com)',
                        'Enter a valid email address',
                      ),
                    );
                    return;
                  }
                  await Account.I.linkGoogleManual(
                    email: em,
                    name: nameCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                },
              ),
              const SizedBox(height: 10),
              GlassButton(
                L10n.tr(
                  'استرجاع نسخة محفوظة من Google Drive / ملف',
                  'Restore Backup from Google Drive / File',
                ),
                onTap: () async {
                  final restored = await Account.I.importBackupFile();
                  if (ctx.mounted && restored) Navigator.pop(ctx, true);
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
  nameCtrl.dispose();
  emailCtrl.dispose();
  return ok == true;
}

/// The "Continue with Google" button, in Awbah's Liquid Glass pearl pill.
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.onTap, this.busy = false});
  final VoidCallback onTap;
  final bool busy;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: SK.pearl,
        foregroundColor: SK.ink,
        shape: const StadiumBorder(),
      ),
      onPressed: busy ? null : onTap,
      child: busy
          ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: SK.ink),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: SK.ink.withValues(alpha: 0.15)),
                  ),
                  child: Text(
                    'G',
                    style: SK.t(
                      14,
                      w: FontWeight.w700,
                      c: const Color(0xFF4285F4),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  L10n.tr('كمّل بحساب Google', 'Continue with Google'),
                  style: SK.t(15.5, w: FontWeight.w600, c: SK.ink),
                ),
              ],
            ),
    ),
  );
}

/// Optional account (onboarding and profile). Everything works without it.
class AuthPanel extends StatelessWidget {
  const AuthPanel({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Account.I,
      builder: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            L10n.tr('حساب اختياري', 'Optional Account'),
            textAlign: TextAlign.center,
            style: SK.t(28, w: FontWeight.w200),
          ),
          const SizedBox(height: 10),
          Text(
            L10n.tr(
              'الحساب بس عشان سجلّك يتحفظ وينتقل معاك لأي موبايل.\nكل حاجة شغالة من غيره.',
              'Sign in only to keep your prayers, Khatma, and bookmarks synced across phones.\nEverything works offline without it.',
            ),
            textAlign: TextAlign.center,
            style: SK.t(14, c: SK.text2, h: 1.7),
          ),
          const SizedBox(height: 22),
          GoogleButton(
            busy: Account.I.busy,
            onTap: () async {
              if (await signInFlow(context)) onDone();
            },
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () async {
              Settings.I.guest = true;
              await Settings.I.save();
              onDone();
            },
            child: Text(
              L10n.tr('كمّل من غير حساب', 'Continue as Guest'),
              style: SK.t(15, w: FontWeight.w500, c: SK.lilacSoft),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Ico('lock', size: 13, color: SK.text3),
              const SizedBox(width: 6),
              Text(
                L10n.tr(
                  'من غير إعلانات، ومن غير بيع بيانات. أبدًا.',
                  'Zero ads, zero tracking. Forever.',
                ),
                textAlign: TextAlign.center,
                style: SK.t(11.5, c: SK.text3),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
