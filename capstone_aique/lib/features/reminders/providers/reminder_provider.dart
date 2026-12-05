import 'package:flutter/foundation.dart';

import '../models/reminder.dart';
import '../repository/reminder_repository.dart';

class ReminderProvider extends ChangeNotifier {
  final ReminderRepository _repository;

  ReminderProvider(this._repository);

  List<Reminder> _reminders = [];

  bool _isLoading = false;
  String? _errorMessage;

  int _requestId = 0;
  bool _disposed = false;

  List<Reminder> get reminders => List.unmodifiable(_reminders);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  Future<void> fetchReminders(
    String userId, {
    bool syncFromCloud = true,
  }) async {
    if (_disposed) return;

    final requestId = ++_requestId;

    _errorMessage = null;
    _setLoading(true);

    try {
      final results = await _repository.loadReminders(
        userId,
        syncFromCloud: syncFromCloud,
      );

      if (_disposed || requestId != _requestId) return;

      _reminders = results;
    } catch (e) {
      if (_disposed || requestId != _requestId) return;

      _errorMessage = 'Failed to load reminders: $e';
    } finally {
      if (!_disposed && requestId == _requestId) {
        _setLoading(false);
      }
    }
  }

  Future<bool> addOrUpdateReminder(Reminder reminder) async {
    if (_disposed || _isLoading) return false;

    final requestId = ++_requestId;

    _errorMessage = null;
    _setLoading(true);

    try {
      await _repository.saveReminder(reminder);

      if (_disposed || requestId != _requestId) {
        return false;
      }

      final results = await _repository.loadReminders(
        reminder.userId,
        syncFromCloud: false,
      );

      if (_disposed || requestId != _requestId) {
        return false;
      }

      _reminders = results;

      return true;
    } catch (e) {
      if (!_disposed && requestId == _requestId) {
        _errorMessage = 'Failed to save reminder: $e';
      }

      return false;
    } finally {
      if (!_disposed && requestId == _requestId) {
        _setLoading(false);
      }
    }
  }

  Future<bool> deleteReminder(String eventId, String userId) async {
    if (_disposed || _isLoading) return false;

    final requestId = ++_requestId;

    _errorMessage = null;
    _setLoading(true);

    try {
      await _repository.removeReminder(eventId, userId);

      if (_disposed || requestId != _requestId) {
        return false;
      }

      final results = await _repository.loadReminders(
        userId,
        syncFromCloud: false,
      );

      if (_disposed || requestId != _requestId) {
        return false;
      }

      _reminders = results;

      return true;
    } catch (e) {
      if (!_disposed && requestId == _requestId) {
        _errorMessage = 'Failed to delete reminder: $e';
      }

      return false;
    } finally {
      if (!_disposed && requestId == _requestId) {
        _setLoading(false);
      }
    }
  }

  List<Reminder> getRemindersForDay(DateTime day) {
    return _reminders.where((reminder) {
      final localDate = reminder.timeInfo.toLocal();

      return localDate.year == day.year &&
          localDate.month == day.month &&
          localDate.day == day.day;
    }).toList()..sort((a, b) => a.timeInfo.compareTo(b.timeInfo));
  }

  void clearReminders() {
    _requestId++;

    _reminders = [];
    _errorMessage = null;
    _isLoading = false;

    if (!_disposed) notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;

    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _requestId++;

    super.dispose();
  }
}
