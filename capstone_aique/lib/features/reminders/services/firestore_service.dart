import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reminder.dart';

class FirestoreService {
  static const String _collectionName = 'reminders';

  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _remindersCollection =>
      _firestore.collection(_collectionName);

  Future<void> upsertReminder(Reminder reminder) async {
    await _remindersCollection
        .doc(reminder.eventId)
        .set(reminder.toJson(), SetOptions(merge: true));
  }

  Future<void> deleteReminder(String eventId) async {
    await _remindersCollection.doc(eventId).delete();
  }

  Future<List<Reminder>> getRemindersForUser(String userId) async {
    final snapshot = await _remindersCollection
        .where('userId', isEqualTo: userId)
        .get();

    final reminders = snapshot.docs.map(_docToReminder).toList()
      ..sort((a, b) => a.timeInfo.compareTo(b.timeInfo));

    return reminders;
  }

  Stream<List<Reminder>> watchRemindersForUser(String userId) {
    return _remindersCollection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final reminders = snapshot.docs.map(_docToReminder).toList()
            ..sort((a, b) => a.timeInfo.compareTo(b.timeInfo));

          return reminders;
        });
  }

  Reminder _docToReminder(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data() ?? {});

    data['eventId'] = data['eventId'] ?? doc.id;

    final rawTime = data['timeInfo'];

    if (rawTime is Timestamp) {
      data['timeInfo'] = rawTime.toDate().toUtc().toIso8601String();
    }

    final rawReminderTime = data['reminderTime'];

    if (rawReminderTime is Timestamp) {
      data['reminderTime'] = rawReminderTime.toDate().toUtc().toIso8601String();
    }

    return Reminder.fromJson(data);
  }
}
