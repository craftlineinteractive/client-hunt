import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/reminders/reminder_scheduler.dart';

/// Android notifications through `flutter_local_notifications`.
///
/// Decisions that matter:
///
/// - **Inexact scheduling** (`AndroidScheduleMode.inexactAllowWhileIdle`), so the
///   app needs neither `SCHEDULE_EXACT_ALARM` nor `USE_EXACT_ALARM`. The OS may
///   deliver a reminder a few minutes after the chosen time; that is acceptable
///   for a follow-up and avoids a permission that Play review scrutinises.
/// - **The lead id is the notification id** (hashed to a stable 31-bit int), so
///   changing a date replaces the notification instead of stacking a second one.
/// - **Wall-clock times** are scheduled in the device's IANA zone; `tz.local`
///   defaults to UTC, so the zone is read from the platform on first use.
/// - **Reboot**: the plugin's `ScheduledNotificationBootReceiver` (declared in the
///   app manifest) restores the alarms; `rescheduleAll` at launch is the safety
///   net for anything the receiver missed.
class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'follow_up_reminders';
  static const String channelName = 'Follow-up reminders';
  static const String channelDescription =
      'Alerts you set on a saved lead so you remember to follow up.';
  static const String icon = 'ic_follow_up';

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<String> _taps = StreamController<String>.broadcast();

  Future<void>? _initializing;
  String? _launchPayload;

  /// The lead id from a tapped notification that launched the app.
  String? takeLaunchPayload() {
    final String? payload = _launchPayload;
    _launchPayload = null;
    return payload;
  }

  /// Initialises the plugin, the channel and the timezone database.
  ///
  /// Safe to call more than once: the first call does the work and later calls
  /// await it. Never throws; a broken notification stack must not stop startup.
  Future<void> ensureInitialized() {
    return _initializing ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      tz.initializeTimeZones();
      try {
        final TimezoneInfo info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (error) {
        debugPrint('[reminders] could not read the device timezone: $error');
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(icon),
        ),
        onDidReceiveNotificationResponse: _onResponse,
        onDidReceiveBackgroundNotificationResponse: _onBackgroundResponse,
      );
      final AndroidFlutterLocalNotificationsPlugin? android = _android;
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
        ),
      );
      // A tap that launched the app is routed by whoever calls
      // takeLaunchPayload() after the first frame.
      try {
        final NotificationAppLaunchDetails? details = await _plugin
            .getNotificationAppLaunchDetails();
        if (details?.didNotificationLaunchApp ?? false) {
          _launchPayload = details?.notificationResponse?.payload;
        }
      } catch (error) {
        debugPrint('[reminders] launch details unavailable: $error');
      }
    } catch (error) {
      debugPrint('[reminders] notification setup failed: $error');
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> ensureReady() => ensureInitialized();

  @override
  Future<ReminderPermission> permissionStatus() async {
    await ensureInitialized();
    final AndroidFlutterLocalNotificationsPlugin? android = _android;
    if (android == null) {
      return ReminderPermission.unsupported;
    }
    try {
      final bool granted = await android.areNotificationsEnabled() ?? false;
      return granted ? ReminderPermission.granted : ReminderPermission.denied;
    } catch (error) {
      debugPrint('[reminders] permission check failed: $error');
      return ReminderPermission.unsupported;
    }
  }

  @override
  Future<ReminderPermission> requestPermission() async {
    await ensureInitialized();
    final AndroidFlutterLocalNotificationsPlugin? android = _android;
    if (android == null) {
      return ReminderPermission.unsupported;
    }
    try {
      final bool? granted = await android.requestNotificationsPermission();
      if (granted == true) {
        return ReminderPermission.granted;
      }
      final bool enabled = await android.areNotificationsEnabled() ?? false;
      return enabled ? ReminderPermission.granted : ReminderPermission.denied;
    } catch (error) {
      debugPrint('[reminders] permission request failed: $error');
      return ReminderPermission.denied;
    }
  }

  @override
  Future<void> schedule(ScheduledReminder reminder) async {
    await ensureInitialized();
    if (!reminder.when.isAfter(DateTime.now())) {
      await cancel(reminder.leadId);
      return;
    }
    try {
      await _plugin.zonedSchedule(
        id: _notificationId(reminder.leadId),
        title: 'Follow up: ${reminder.leadName}',
        body: _bodyOf(reminder),
        scheduledDate: tz.TZDateTime.from(reminder.when, tz.local),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            // One reminder per lead: replacing keeps the tray honest.
            onlyAlertOnce: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: reminder.leadId,
      );
    } catch (error) {
      debugPrint('[reminders] could not schedule ${reminder.leadId}: $error');
    }
  }

  /// Debug only: posts a notification immediately, for the device check.
  ///
  /// Uses the real channel, so it proves the permission, the channel and the
  /// tray icon together without waiting for an alarm.
  Future<void> showTestReminder({
    required String title,
    required String body,
  }) async {
    await ensureInitialized();
    try {
      await _plugin.show(
        id: 991199,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
          ),
        ),
        payload: debugTestLeadId,
      );
    } catch (error) {
      debugPrint('[reminders] could not show the test reminder: $error');
    }
  }

  /// The lead id the debug test reminder carries; tapping it opens the
  /// not-found state unless the gallery found a saved lead to use instead.
  static const String debugTestLeadId = 'debug-test-reminder';

  @override
  Future<void> cancel(String leadId) async {
    await ensureInitialized();
    try {
      await _plugin.cancel(id: _notificationId(leadId));
    } catch (error) {
      debugPrint('[reminders] could not cancel $leadId: $error');
    }
  }

  @override
  Future<void> cancelAll() async {
    await ensureInitialized();
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('[reminders] could not cancel all: $error');
    }
  }

  @override
  Future<void> rescheduleAll(Iterable<ScheduledReminder> reminders) async {
    await ensureInitialized();
    final DateTime now = DateTime.now();
    for (final ScheduledReminder reminder in reminders) {
      if (reminder.when.isAfter(now)) {
        await schedule(reminder);
      } else {
        await cancel(reminder.leadId);
      }
    }
  }

  @override
  Stream<String> get taps => _taps.stream;

  /// The note's first line, or the generic body.
  static String _bodyOf(ScheduledReminder reminder) {
    final String firstLine = (reminder.body ?? '')
        .split('\n')
        .firstWhere((String line) => line.trim().isNotEmpty, orElse: () => '')
        .trim();
    return firstLine.isEmpty ? 'Time to follow up' : firstLine;
  }

  /// A stable positive 31-bit id from the lead id.
  static int _notificationId(String leadId) {
    int hash = 0;
    for (final int unit in leadId.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }

  void _onResponse(NotificationResponse response) {
    final String? payload = response.payload;
    if (payload != null && payload.isNotEmpty) {
      _taps.add(payload);
    }
  }

  /// Background taps only record the payload; the app routes it when it resumes.
  @pragma('vm:entry-point')
  static void _onBackgroundResponse(NotificationResponse response) {
    // Nothing to do off the UI isolate: the tap already opens the app, and the
    // launch payload (or the next foreground tap) carries the lead id.
  }

  /// Releases the tap stream.
  Future<void> dispose() => _taps.close();
}
