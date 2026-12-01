/// The two derived price labels on the paywall.
///
/// Both take the offer amounts, so a store that returns different numbers
/// changes the copy automatically. No screen may compute either label itself.
abstract final class PlanMath {
  /// Whole percent saved by paying yearly instead of twelve monthly charges.
  ///
  /// `1 - yearly / (monthly × 12)`, rounded to the nearest whole percent and
  /// clamped to 0–100. With the approved amounts this is 16%.
  static int savingPercent({
    required int yearlyRupees,
    required int monthlyRupees,
  }) {
    if (yearlyRupees <= 0 || monthlyRupees <= 0) {
      throw ArgumentError('Offer amounts must be positive');
    }
    final double ratio = 1 - yearlyRupees / (monthlyRupees * 12);
    return (ratio * 100).round().clamp(0, 100);
  }

  /// Indian digit grouping with the rupee glyph.
  ///
  /// Used for the derived per-month amount, which has no store string of its
  /// own. Display prices from an offer keep their store formatting.
  static String formatRupees(int amount) {
    final String digits = amount.abs().toString();
    if (digits.length <= 3) {
      return '₹$digits';
    }
    final String lastThree = digits.substring(digits.length - 3);
    final String rest = digits.substring(0, digits.length - 3);
    final StringBuffer grouped = StringBuffer();
    for (int index = 0; index < rest.length; index++) {
      final int remaining = rest.length - index;
      grouped.write(rest[index]);
      if (remaining > 1 && remaining % 2 == 0) {
        grouped.write(',');
      }
    }
    return '₹$grouped,$lastThree';
  }

  /// Whole rupees per month when a yearly amount is spread over twelve months.
  ///
  /// The yearly amount divided by twelve, rounded to the nearest rupee.
  static int perMonthRupees(int yearlyRupees) {
    if (yearlyRupees <= 0) {
      throw ArgumentError('A yearly amount must be positive');
    }
    return (yearlyRupees / 12).round();
  }
}
