import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../reminders/reminder_scheduler.dart';
import '../repositories/lead_repository.dart';
import '../repositories/search_history_repository.dart';
import '../repositories/settings_repository.dart';

/// What a maintenance action changed.
///
/// Counts instead of bare success, so the snackbar can say "Deleted 128 saved
/// leads." and a test can prove what happened.
@immutable
class DataMaintenanceResult {
  const DataMaintenanceResult({
    this.deletedSavedLeads = 0,
    this.clearedHistory = false,
    this.didResetSettings = false,
  });

  /// Saved leads removed by [DataMaintenance.clearSavedLeads].
  final int deletedSavedLeads;

  /// True when [DataMaintenance.clearHistory] ran.
  final bool clearedHistory;

  /// True when [DataMaintenance.resetSettings] ran.
  final bool didResetSettings;

  @override
  String toString() =>
      'DataMaintenanceResult($deletedSavedLeads leads, '
      'history: $clearedHistory, settings: $didResetSettings)';
}

/// The Settings screen's three data actions.
///
/// Deliberately constructed with **only** the three stores it may touch. It has
/// no subscription repository and no quota repository, so clearing data cannot
/// change the plan or today's search allowance even by mistake — the guarantee
/// is structural, not a comment.
class DataMaintenance {
  const DataMaintenance({
    required this.leads,
    required this.history,
    required this.settings,
    this.reminders,
  });

  /// Saved leads and lists.
  final LeadRepository leads;

  /// Recent searches.
  final SearchHistoryRepository history;

  /// App settings.
  final SettingsRepository settings;

  /// Reminders, cancelled when the leads they belong to are deleted. Optional so
  /// a test that only exercises settings does not need one.
  final ReminderScheduler? reminders;

  /// Removes recent searches. Saved leads are untouched.
  Future<DataMaintenanceResult> clearHistory() async {
    await history.clear();
    return const DataMaintenanceResult(clearedHistory: true);
  }

  /// Removes every saved lead, including notes, tags and follow-ups.
  ///
  /// Lists are kept; their membership empties, so each list remains with a zero
  /// count. Search history is untouched.
  Future<DataMaintenanceResult> clearSavedLeads() async {
    final int deleted = await leads.deleteAllSaved();
    // Every saved lead is gone, so every reminder is too.
    await reminders?.cancelAll();
    return DataMaintenanceResult(deletedSavedLeads: deleted);
  }

  /// Returns settings to their defaults. Saved leads, history, subscription and
  /// quota are all untouched.
  Future<DataMaintenanceResult> resetSettings() async {
    await settings.reset();
    return const DataMaintenanceResult(didResetSettings: true);
  }
}

/// The app's maintenance service, backed by the live stores.
final Provider<DataMaintenance> dataMaintenanceProvider =
    Provider<DataMaintenance>((Ref ref) {
      return DataMaintenance(
        leads: ref.watch(leadRepositoryProvider),
        history: ref.watch(searchHistoryRepositoryProvider),
        settings: ref.watch(settingsRepositoryProvider),
        reminders: ref.watch(reminderSchedulerProvider),
      );
    });
