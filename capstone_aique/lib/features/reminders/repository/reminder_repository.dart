import 'package:flutter/foundation.dart';

import '../models/reminder.dart';
import '../services/firestore_service.dart';
import '../services/sqlite_service.dart';

class ReminderRepository {
  final SqliteService localService;
  final FirestoreService cloudService;

  ReminderRepository({required this.localService, required this.cloudService});

  Future<List<Reminder>> loadReminders(
    String userId, {
    bool syncFromCloud = true,
  }) async {
    final localReminders = await localService.getRemindersForUser(userId);

    if (!syncFromCloud) {
      return localReminders;
    }

    try {
      final cloudReminders = await cloudService.getRemindersForUser(userId);

      await localService.upsertReminders(cloudReminders);

      return await localService.getRemindersForUser(userId);
    } catch (e) {
      debugPrint('Cloud retrieval failed: $e');
      return localReminders;
    }
  }

  Future<void> saveReminder(Reminder reminder) async {
    await localService.upsertReminder(reminder);

    try {
      await cloudService.upsertReminder(reminder);
    } catch (e) {
      debugPrint('Cloud synchronization failed: $e');
    }
  }

  Future<void> removeReminder(String eventId, String userId) async {
    await localService.deleteReminder(eventId, userId);

    try {
      await cloudService.deleteReminder(eventId);
    } catch (e) {
      debugPrint('Cloud deletion failed: $e');
    }
  }

  Future<Reminder?> getReminderById(String eventId, String userId) async {
    return localService.getReminderById(eventId, userId);
  }

  Future<void> close() async {
    await localService.close();
  }
}
