import '../repositories/contact_launcher.dart';

/// Store actions that are not subscription reads or purchases.
///
/// The real implementations (Play's in-app review flow and the advertising ID
/// settings screen) arrive with prompt E; in B8 a recorder proves each row wired
/// the right action. The return value is the same [ContactLaunchResult] the rest
/// of the app uses, so failure copy is already standardized.
abstract interface class StoreActions {
  /// Opens the Play Store rating flow for this app.
  Future<ContactLaunchResult> rateApp();

  /// Opens the system advertising-ID settings screen.
  Future<ContactLaunchResult> openAdvertisingSettings();
}
