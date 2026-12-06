import 'package:flutter/foundation.dart';

/// Whether the app may post notifications.
enum ReminderPermission {
  /// Notifications can be posted (granted now, or already granted).
  granted,

  /// The user declined once; asking again is still allowed.
  denied,

  /// The user declined permanently (or the system will not ask again): only the
  /// system settings screen can change it.
  permanentlyDenied,

  /// The platform has no notification permission (pre-Android 13) or the build
  /// has no scheduler at all: reminders are simply not available.
  unsupported,
}

/// A reminder to restore after a restart.
@immutable
class ScheduledReminder {
  const ScheduledReminder({
    required this.leadId,
    required this.leadName,
    required this.when,
    this.body,
  });

  /// The saved lead this reminder belongs to.
  final String leadId;

  /// Shown in the notification title: `Follow up: <name>`.
  final String leadName;

  /// The moment the reminder should appear. Past values are skipped.
  final DateTime when;

  /// The first line of the lead's note, or null for the generic body.
  final String? body;
}

/// Schedules and cancels follow-up reminders.
///
/// One interface, two implementations: the real one posts Android notifications
/// (inexact alarms, so no exact-alarm permission is needed), and the recording
/// fake is used by tests and by any build without a platform channel.
///
/// A reminder is **always** identified by its lead id, so setting a new date
/// replaces the old notification instead of adding a second one.
abstract interface class ReminderScheduler {
  /// Prepares the platform channel (timezones, channel, launch payload).
  ///
  /// Called after the first frame; the fake is always ready.
  Future<void> ensureReady();

  /// The current permission, without asking.
  Future<ReminderPermission> permissionStatus();

  /// Asks the system, once the user has chosen a follow-up date.
  Future<ReminderPermission> requestPermission();

  /// Schedules (or replaces) the reminder for [leadId].
  ///
  /// A [when] in the past is ignored: the reminder is cancelled instead.
  Future<void> schedule(ScheduledReminder reminder);

  /// Cancels the reminder for [leadId], if any.
  Future<void> cancel(String leadId);

  /// Cancels every reminder.
  Future<void> cancelAll();

  /// Restores [reminders] after a restart, skipping any in the past.
  Future<void> rescheduleAll(Iterable<ScheduledReminder> reminders);

  /// Lead ids from tapped notifications, cold start included.
  Stream<String> get taps;
}
