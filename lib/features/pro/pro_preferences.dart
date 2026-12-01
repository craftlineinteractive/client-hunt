import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The plan the user last picked, for the rest of the app session.
///
/// Null means "no choice yet", so the controller selects Yearly. It is never
/// persisted: prompt C owns stored preferences, and a plan is a purchase
/// intention rather than a setting.
class ProPlanPreferenceController extends Notifier<String?> {
  @override
  String? build() => null;

  /// Remembers the plan id.
  void select(String planId) => state = planId;
}

/// Session-scoped selected plan id.
final NotifierProvider<ProPlanPreferenceController, String?>
proPlanPreferenceProvider =
    NotifierProvider<ProPlanPreferenceController, String?>(
      ProPlanPreferenceController.new,
    );
