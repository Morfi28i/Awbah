import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/screens/watch_faces.dart';

DialData sample() => DialData(
  ar: true,
  hijri: '١٩ جمادى الآخرة ١٤٤٨',
  times: const [
    ('الفجر', '5:02 ص'),
    ('الظهر', '11:48 ص'),
    ('العصر', '2:39 م'),
    ('المغرب', '5:00 م'),
    ('العشاء', '6:20 م'),
  ],
);

void main() {
  test('every dial renders at the watch\'s exact pixel size', () async {
    for (final s in watchScreens) {
      for (final st in DialStyle.values) {
        final png = await renderDial(s, st, sample());
        final head = ByteData.sublistView(png, 16, 24);
        expect(
          (head.getUint32(0), head.getUint32(4)),
          (s.w, s.h),
          reason: '${s.w}x${s.h} ${st.name}',
        );
      }
    }
  });
}
