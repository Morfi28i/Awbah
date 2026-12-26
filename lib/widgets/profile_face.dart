import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/settings.dart';
import '../services/drive_backup.dart';
import '../services/local_backup.dart';

/// Who you are, as a picture: your own photo, else the Google one, else the
/// first letter of your name, else [empty].
class ProfileFace extends StatelessWidget {
  const ProfileFace({
    super.key,
    required this.size,
    required this.letter,
    required this.empty,
  });
  final double size;
  final TextStyle letter;
  final Widget empty;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([LocalBackup.I, DriveBackup.I]),
    builder: (context, _) {
      final name = Settings.I.name.trim();
      final plain = name.isEmpty
          ? empty
          : Text(name.characters.first, style: letter);
      final own = LocalBackup.I.profilePhoto;
      final google = DriveBackup.I.accountPhotoUrl ?? '';
      Widget image(ImageProvider p) => Image(
        image: p,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => plain,
      );
      return Center(
        child: own != null && own.startsWith('/')
            ? image(FileImage(File(own)))
            // '' = the user took the picture off
            : own == null && google.isNotEmpty
            ? image(NetworkImage(google))
            : plain,
      );
    },
  );
}
