import 'package:material_ui/material_ui.dart';

import '../data/l10n.dart';
import '../screens/profile.dart';
import '../services/drive_backup.dart';
import '../services/haptics.dart';
import '../theme.dart';
import 'google_badge.dart';
import 'ico.dart';
import 'motion.dart';

/// T-77: a plain «Sign in with Google» button for whoever skipped it on the
/// first launch (More and the top of Settings). Gone once signed in.
class GoogleSignInTile extends StatefulWidget {
  const GoogleSignInTile({super.key, this.padding = EdgeInsets.zero});
  final EdgeInsets padding;
  @override
  State<GoogleSignInTile> createState() => _GoogleSignInTileState();
}

class _GoogleSignInTileState extends State<GoogleSignInTile> {
  @override
  void initState() {
    super.initState();
    if (DriveBackup.available) DriveBackup.I.init();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: DriveBackup.I,
    builder: (context, _) {
      if (!DriveBackup.available || DriveBackup.I.linked) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: widget.padding,
        child: Semantics(
          button: true,
          child: PressScale(
            onTap: () {
              Haptics.selectionClick();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ProfileScreen(signIn: true),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: SK.isDark
                    ? SK.pearl.withValues(alpha: 0.08)
                    : SK.surfaceSoft,
                border: Border.all(color: SK.lilac.withValues(alpha: 0.42)),
              ),
              child: Row(
                children: [
                  const GoogleBadge(size: 24),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          L10n.tr(
                            'تسجيل الدخول بحساب Google',
                            'Sign in with Google',
                          ),
                          style: SK.t(14.5, w: FontWeight.w600),
                        ),
                        Text(
                          L10n.tr(
                            'سجلّك على الجهاز ده بس',
                            'Your record is on this device only',
                          ),
                          style: SK.t(11.5, c: SK.text2),
                        ),
                      ],
                    ),
                  ),
                  Ico('fwd', size: 14, color: SK.text3),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
