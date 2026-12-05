class Reminder {
  final String eventId;
  final String title;
  final String type; // event, appointment, or deadline
  final String location;
  final DateTime timeInfo;
  final String userId;
  final DateTime? reminderTime;

  const Reminder({
    required this.eventId,
    required this.title,
    required this.type,
    required this.location,
    required this.timeInfo,
    required this.userId,
    this.reminderTime,
  });

  Reminder copyWith({
    String? eventId,
    String? title,
    String? type,
    String? location,
    DateTime? timeInfo,
    String? userId,
    DateTime? reminderTime,
    bool clearReminderTime = false,
  }) {
    return Reminder(
      eventId: eventId ?? this.eventId,
      title: title ?? this.title,
      type: type ?? this.type,
      location: location ?? this.location,
      timeInfo: timeInfo ?? this.timeInfo,
      userId: userId ?? this.userId,
      reminderTime: clearReminderTime
          ? null
          : reminderTime ?? this.reminderTime,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'eventId': eventId,
      'title': title,
      'type': type,
      'location': location,
      'timeInfo': timeInfo.toUtc().toIso8601String(),
      'userId': userId,
      'reminderTime': reminderTime?.toUtc().toIso8601String(),
    };
  }

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      eventId: json['eventId'] as String,
      title: json['title'] as String,
      type: json['type'] as String,
      location: json['location'] as String,
      timeInfo: DateTime.parse(json['timeInfo'] as String),
      userId: json['userId'] as String,
      reminderTime: json['reminderTime'] == null
          ? null
          : DateTime.parse(json['reminderTime'] as String),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Reminder &&
        other.eventId == eventId &&
        other.title == title &&
        other.type == type &&
        other.location == location &&
        other.timeInfo.isAtSameMomentAs(timeInfo) &&
        other.userId == userId &&
        other.reminderTime?.microsecondsSinceEpoch ==
            reminderTime?.microsecondsSinceEpoch;
  }

  @override
  int get hashCode => Object.hash(
    eventId,
    title,
    type,
    location,
    timeInfo.microsecondsSinceEpoch,
    userId,
    reminderTime?.microsecondsSinceEpoch,
  );

  @override
  String toString() {
    return 'Reminder(eventId: $eventId, title: $title, '
        'type: $type, location: $location, '
        'timeInfo: $timeInfo, userId: $userId, '
        'reminderTime: $reminderTime)';
  }
}
