import 'dart:async';

import '../../domain/reminders/reminder_scheduler.dart';

/// Records reminders instead of posting them.
///
/// The default scheduler in tests and in debug builds without a notification
/// channel. Every call is inspectable, so the scheduling rules (past dates,
/// replace, cancel on delete) can be tested without a device.
class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({
    ReminderPermission permission = ReminderPermission.granted,
    DateTime Function()? clock,
  }) : _permission = permission, // ignore: prefer_initializing_formals
       _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, ScheduledReminder> _scheduled =
      <String, ScheduledReminder>{};
  final StreamController<String> _taps = StreamController<String>.broadcast();

  ReminderPermission _permission;

  /// Requests made, in order.
  int requests = 0;

  /// Every schedule call, including the ones ignored as past.
  final List<ScheduledReminder> scheduleCalls = <ScheduledReminder>[];

  /// What is currently scheduled, by lead id.
  Map<String, ScheduledReminder> get scheduled =>
      Map<String, ScheduledReminder>.unmodifiable(_scheduled);

  /// Replaces the answer for both [permissionStatus] and [requestPermission].
  void setPermission(ReminderPermission permission) => _permission = permission;

  /// Simulates the user tapping a notification.
  void tap(String leadId) => _taps.add(leadId);

  @override
  Future<void> ensureReady() async {}

  @override
  Future<ReminderPermission> permissionStatus() async => _permission;

  @override
  Future<ReminderPermission> requestPermission() async {
    requests++;
    return _permission;
  }

  @override
  Future<void> schedule(ScheduledReminder reminder) async {
    scheduleCalls.add(reminder);
    if (!reminder.when.isAfter(_clock())) {
      _scheduled.remove(reminder.leadId);
      return;
    }
    _scheduled[reminder.leadId] = reminder;
  }

  @override
  Future<void> cancel(String leadId) async {
    _scheduled.remove(leadId);
  }

  @override
  Future<void> cancelAll() async {
    _scheduled.clear();
  }

  @override
  Future<void> rescheduleAll(Iterable<ScheduledReminder> reminders) async {
    for (final ScheduledReminder reminder in reminders) {
      if (reminder.when.isAfter(_clock())) {
        _scheduled[reminder.leadId] = reminder;
      }
    }
  }

  @override
  Stream<String> get taps => _taps.stream;

  /// Releases the tap stream.
  Future<void> dispose() => _taps.close();
}
