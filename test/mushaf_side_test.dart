import 'package:flutter_test/flutter_test.dart';
import 'package:sakina/screens/quran_reader.dart';

/// T-77: the little Mushaf by the page number, as in the printed Madani copy.
void main() {
  test('odd pages are the right-hand page, even the left', () {
    expect(isRightPage(1), isTrue); // al-Fatiha
    expect(isRightPage(2), isFalse); // start of al-Baqarah
    expect(isRightPage(603), isTrue);
    expect(isRightPage(604), isFalse);
  });
}
