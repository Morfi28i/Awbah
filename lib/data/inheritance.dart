/// The shares of a husband or wife, the parents and the children, as fractions
/// of the estate after debts and bequests.
///
/// An-Nisa 11–12 for the fixed shares; «ألحقوا الفرائض بأهلها، فما بقي فهو لأولى
/// رجل ذكر» (al-Bukhari 6732, Muslim 1615) for what is left. Checked against
/// Dar al-Ifta al-Misriyyah's own answers (13930, 13468) in the tests.
///
/// It does not know about brothers and sisters, grandparents or grandchildren,
/// so [rest] is what those (or, with none of them, a return to the holders of
/// fixed shares) would take.
typedef Shares = ({
  double spouse,
  double mother,
  double father,
  double sons,
  double daughters,

  /// Left over with no son and no father to take it.
  double rest,

  /// The fixed shares came to more than the whole, so each was cut in
  /// proportion (العول).
  bool reduced,
});

Shares inheritance({
  required bool husband,
  required bool mother,
  required bool father,
  required int sons,
  required int daughters,
}) {
  final children = sons + daughters > 0;
  final spouse = husband
      ? (children ? 1 / 4 : 1 / 2)
      : (children ? 1 / 8 : 1 / 4);
  // with both parents and no children the mother has a third of what the
  // spouse leaves, not of the whole: Umar's ruling, held by the majority
  final mum = !mother
      ? 0.0
      : children
      ? 1 / 6
      : father
      ? (1 - spouse) / 3
      : 1 / 3;
  final dad = father && children ? 1 / 6 : 0.0;
  // beside a son daughters share the rest with him; alone they have a fixed part
  final girls = sons > 0 || daughters == 0
      ? 0.0
      : daughters == 1
      ? 1 / 2
      : 2 / 3;
  final fixed = spouse + mum + dad + girls;
  if (fixed > 1 + 1e-9) {
    return (
      spouse: spouse / fixed,
      mother: mum / fixed,
      father: dad / fixed,
      sons: 0,
      daughters: girls / fixed,
      rest: 0,
      reduced: true,
    );
  }
  final left = 1 - fixed;
  final parts = sons * 2 + daughters;
  return (
    spouse: spouse,
    mother: mum,
    father: dad + (father && sons == 0 ? left : 0),
    sons: sons > 0 ? left * sons * 2 / parts : 0,
    daughters: girls + (sons > 0 ? left * daughters / parts : 0),
    rest: father || sons > 0 ? 0 : left,
    reduced: false,
  );
}
