// T-102: memorizing by letting the words go, a few at a time.

/// Which words of a passage are hidden at each stage. A word that is gone at
/// one stage stays gone at the next, and the same passage always hides the same
/// words, so the eye learns the ayah and not a new puzzle.
abstract final class Fade {
  static const stages = 5;

  /// 0 all shown · 1 a quarter hidden · 2 half · 3 only each ayah's first word
  /// left · 4 all hidden.
  static bool hidden(
    int stage, {
    required int surah,
    required int ayah,
    required int word,
    required int words,
  }) {
    if (stage <= 0) return false;
    if (stage >= 4) return true;
    if (word == 0) return false;
    if (stage == 3) return true;
    // words after the first take turns, starting at a place of the ayah's own
    final turn = (word - 1 + surah * 7 + ayah * 3) % 4;
    return stage == 1 ? turn == 0 : turn == 0 || turn == 2;
  }
}
