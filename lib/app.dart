import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'core/constants/app_strings.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'data/reminders/local_reminder_scheduler.dart';
import 'domain/models/models.dart';
import 'domain/reminders/reminder_scheduler.dart';
import 'domain/saved/saved.dart';
import 'domain/saved/saved_query.dart';

/// Root widget: wires the router and both themes to the theme-mode provider.
///
/// It also owns the two reminder jobs that must happen **after** the first
/// frame, never before it:
///
/// 1. restore the saved leads' reminders (`rescheduleAll`), so a reboot or a
///    reinstall cannot leave a follow-up silent;
/// 2. route a notification tap — cold start through the launch payload, warm
///    start through the scheduler's tap stream — to Lead Detail.
class ClientHuntApp extends ConsumerStatefulWidget {
  const ClientHuntApp({super.key});

  @override
  ConsumerState<ClientHuntApp> createState() => _ClientHuntAppState();
}

class _ClientHuntAppState extends ConsumerState<ClientHuntApp> {
  StreamSubscription<String>? _taps;

  @override
  void initState() {
    super.initState();
    final ReminderScheduler scheduler = ref.read(reminderSchedulerProvider);
    _taps = scheduler.taps.listen(_openLead);
    // After the first frame: the database opens on first use, not at launch.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_restoreReminders(scheduler));
      // Keep Android's per-app night mode in step with the saved theme, so the
      // launch window of the next start matches instead of flashing.
      unawaited(
        ref.read(appNightModeProvider).apply(ref.read(themeModeProvider)),
      );
    });
  }

  @override
  void dispose() {
    _taps?.cancel();
    super.dispose();
  }

  /// Re-schedules every future reminder from the saved store.
  Future<void> _restoreReminders(ReminderScheduler scheduler) async {
    try {
      await scheduler.ensureReady();
      final String? launchPayload = scheduler is LocalReminderScheduler
          ? scheduler.takeLaunchPayload()
          : null;
      if (launchPayload != null && mounted) {
        _openLead(launchPayload);
      }
      final SavedSnapshot snapshot = await ref
          .read(leadRepositoryProvider)
          .watchSaved(const SavedQuery())
          .first;
      final List<ScheduledReminder> reminders = <ScheduledReminder>[
        for (final Lead lead in snapshot.leads)
          if (lead.reminderAt case final DateTime at)
            ScheduledReminder(
              leadId: lead.id,
              leadName: lead.name,
              when: at,
              body: lead.note,
            ),
      ];
      await scheduler.rescheduleAll(reminders);
    } catch (error) {
      debugPrint('[app] could not restore reminders: $error');
    }
  }

  void _openLead(String leadId) {
    if (!mounted || leadId.isEmpty) {
      return;
    }
    // The Lead Detail screen shows its existing not-found state if the lead is
    // gone, so no existence check is needed here.
    if (appRouter.state.uri.path == AppRoutes.leadDetailPath(leadId)) {
      return;
    }
    unawaited(appRouter.push<void>(AppRoutes.leadDetailPath(leadId)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      routerConfig: appRouter,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
    );
  }
}
