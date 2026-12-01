/// The two derived price labels on the paywall.
///
/// Both take the offer amounts, so a store that returns different numbers
/// changes the copy automatically. No screen may compute either label itself.
abstract final class PlanMath {
  /// Whole percent saved by paying yearly instead of twelve monthly charges.
  ///
  /// `1 - yearly / (monthly × 12)`, rounded to the nearest whole percent and
  /// clamped to 0–100. With ₹2,999 / ₹299 this is 16 (₹3,588 → 16.4%).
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

  /// Whole rupees per month when a yearly amount is spread over twelve months.
  ///
  /// ₹2,999 / 12 = 249.9 → 250.
  static int perMonthRupees(int yearlyRupees) {
    if (yearlyRupees <= 0) {
      throw ArgumentError('A yearly amount must be positive');
    }
    return (yearlyRupees / 12).round();
  }
}
