import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/reminders/reminder_scheduler.dart';
import 'package:clienthunt/domain/settings/data_maintenance.dart';
import 'package:clienthunt/features/lead_detail/lead_detail_controller.dart';
import 'package:clienthunt/features/lead_detail/lead_detail_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The scheduling rules, without a device: the fake scheduler records what the
/// screens asked for.
void main() {
  final DateTime now = DateTime.now();
  final DateTime future = now.add(const Duration(days: 2));
  final DateTime past = now.subtract(const Duration(days: 1));

  late DummyDataSet data;
  late Lead savedLead;
  late FakeReminderScheduler scheduler;
  late ProviderContainer container;

  setUp(() {
    data = DummyData.build(now: now);
    savedLead = data.savedLeads.first;
    scheduler = FakeReminderScheduler(clock: () => now);
    container = ProviderContainer(
      overrides: [
        reminderSchedulerProvider.overrideWithValue(scheduler),
        leadRepositoryProvider.overrideWithValue(
          FakeLeadRepository(data: data),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  LeadDetailController controllerFor(String id) {
    // An autoDispose family is disposed as soon as nothing listens, so the
    // screen's own subscription is simulated here.
    final ProviderSubscription<LeadDetailState> subscription = container.listen(
      leadDetailControllerProvider(id),
      (LeadDetailState? _, LeadDetailState _) {},
    );
    addTearDown(subscription.close);
    return container.read(leadDetailControllerProvider(id).notifier);
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  test('a future follow-up date schedules a reminder for that lead', () async {
    final LeadDetailController controller = controllerFor(savedLead.id);
    await settle();

    await controller.setFollowUp(future);
    await settle();

    final ScheduledReminder reminder = scheduler.scheduled[savedLead.id]!;
    expect(reminder.when, future);
    expect(reminder.leadName, savedLead.name);
    expect(controller.current.followUp, future);
  });

  test('a date in the past is saved but not scheduled', () async {
    final LeadDetailController controller = controllerFor(savedLead.id);
    await settle();

    await controller.setFollowUp(past);
    await settle();

    expect(controller.current.followUp, past);
    expect(scheduler.scheduled, isEmpty);
  });

  test('changing the date replaces the reminder', () async {
    final LeadDetailController controller = controllerFor(savedLead.id);
    await settle();
    await controller.setFollowUp(future);
    final DateTime later = future.add(const Duration(days: 1));

    await controller.setFollowUp(later);
    await settle();

    expect(scheduler.scheduled, hasLength(1));
    expect(scheduler.scheduled[savedLead.id]!.when, later);
  });

  test('clearing the date cancels the reminder', () async {
    final LeadDetailController controller = controllerFor(savedLead.id);
    await settle();
    await controller.setFollowUp(future);
    await settle();

    await controller.clearFollowUp();
    await settle();

    expect(scheduler.scheduled, isEmpty);
    expect(controller.current.followUp, isNull);
  });

  test(
    'a denied permission still saves the date and reports the state',
    () async {
      scheduler.setPermission(ReminderPermission.denied);
      final LeadDetailController controller = controllerFor(savedLead.id);
      await settle();

      await controller.setFollowUp(future);
      await settle();

      expect(controller.current.followUp, future);
      expect(controller.current.reminderPermission, ReminderPermission.denied);
      expect(
        scheduler.requests,
        1,
        reason: 'asked once, when the date was set',
      );
    },
  );

  test('the permission is asked only when a date is set', () async {
    controllerFor(savedLead.id);
    await settle();
    expect(scheduler.requests, 0);
  });

  test('clearing all saved leads cancels every reminder', () async {
    final DataMaintenance maintenance = DataMaintenance(
      leads: container.read(leadRepositoryProvider),
      history: container.read(searchHistoryRepositoryProvider),
      settings: container.read(settingsRepositoryProvider),
      reminders: scheduler,
    );
    await scheduler.schedule(
      ScheduledReminder(
        leadId: savedLead.id,
        leadName: savedLead.name,
        when: future,
      ),
    );

    await maintenance.clearSavedLeads();

    expect(scheduler.scheduled, isEmpty);
  });

  test('rescheduling skips dates already past', () async {
    await scheduler.rescheduleAll(<ScheduledReminder>[
      ScheduledReminder(leadId: 'a', leadName: 'Past', when: past),
      ScheduledReminder(leadId: 'b', leadName: 'Future', when: future),
    ]);

    expect(scheduler.scheduled.keys, <String>['b']);
  });

  test('a tap carries the lead id it was posted for', () async {
    final List<String> tapped = <String>[];
    final subscription = scheduler.taps.listen(tapped.add);

    scheduler.tap(savedLead.id);
    await settle();

    expect(tapped, <String>[savedLead.id]);
    await subscription.cancel();
  });
}
