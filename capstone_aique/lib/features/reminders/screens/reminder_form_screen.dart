import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../users/providers/auth_provider.dart';

import '../models/reminder.dart';
import '../providers/reminder_provider.dart';

class ReminderFormScreen extends StatefulWidget {
  final Reminder? existingReminder;

  const ReminderFormScreen({super.key, this.existingReminder});

  @override
  State<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends State<ReminderFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _locationController;

  static const List<String> _types = ['event', 'appointment', 'deadline'];

  late String _selectedType;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;

  DateTime? _reminderTime;

  bool _alarmEnabled = false;
  bool _isSaving = false;

  DateTime get _eventDateTime => DateTime(
    _selectedDate.year,
    _selectedDate.month,
    _selectedDate.day,
    _selectedTime.hour,
    _selectedTime.minute,
  );

  @override
  void initState() {
    super.initState();

    final existing = widget.existingReminder;

    _titleController = TextEditingController(text: existing?.title ?? '');

    _locationController = TextEditingController(text: existing?.location ?? '');

    final initialType = existing?.type.toLowerCase();

    _selectedType = _types.contains(initialType) ? initialType! : 'event';

    final initialDateTime =
        existing?.timeInfo.toLocal() ??
        DateTime.now().add(const Duration(hours: 1));

    _selectedDate = DateTime(
      initialDateTime.year,
      initialDateTime.month,
      initialDateTime.day,
    );

    _selectedTime = TimeOfDay.fromDateTime(initialDateTime);

    _reminderTime = existing?.reminderTime?.toLocal();

    _alarmEnabled = _reminderTime != null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _pickAlarmTime() async {
    final initial = _reminderTime ?? _eventDateTime;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );

    if (time == null || !mounted) return;

    setState(() {
      _reminderTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _saveReminder() async {
    if (!_formKey.currentState!.validate()) return;

    final userId = context.read<AuthProvider>().user?.uid;

    if (userId == null) return;

    if (_alarmEnabled &&
        (_reminderTime == null ||
            _reminderTime!.isAfter(_eventDateTime) ||
            !_reminderTime!.isAfter(DateTime.now()))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select a future alarm time no later than the event.'),
        ),
      );
      return;
    }

    final provider = context.read<ReminderProvider>();

    setState(() => _isSaving = true);

    try {
      final reminder = Reminder(
        eventId: widget.existingReminder?.eventId ?? const Uuid().v4(),
        title: _titleController.text.trim(),
        type: _selectedType,
        location: _locationController.text.trim(),
        timeInfo: _eventDateTime.toUtc(),
        userId: userId,
        reminderTime: _alarmEnabled ? _reminderTime?.toUtc() : null,
      );

      final success = await provider.addOrUpdateReminder(reminder);

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reminder saved successfully.')),
        );

        Navigator.of(context).pop(reminder);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Unable to save reminder.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String _capitalize(String value) {
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final isEditing = widget.existingReminder != null;

    return Scaffold(
      appBar: AppHeader(username: auth.username),
      drawer: AppDrawer(username: auth.username, email: auth.email),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const BackButton(),
                Text(
                  isEditing ? 'Edit Reminder' : 'New Reminder',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                prefixIcon: Icon(Icons.title),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a title';
                }

                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              decoration: const InputDecoration(
                labelText: 'Type',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: _types.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(_capitalize(type)),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedType = value);
                }
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Location',
                hintText: 'Complete street address',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a location';
                }

                return null;
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Date'),
              subtitle: Text(DateFormat.yMMMMd().format(_selectedDate)),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pickDate,
            ),
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Time'),
              subtitle: Text(_selectedTime.format(context)),
              trailing: const Icon(Icons.chevron_right),
              onTap: _pickTime,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.alarm),
              title: const Text('Enable Alarm'),
              value: _alarmEnabled,
              onChanged: (value) {
                setState(() {
                  _alarmEnabled = value;

                  if (value) {
                    _reminderTime ??= _eventDateTime;
                  } else {
                    _reminderTime = null;
                  }
                });
              },
            ),
            if (_alarmEnabled)
              ListTile(
                leading: const Icon(Icons.notifications),
                title: const Text('Alarm Date and Time'),
                subtitle: Text(
                  _reminderTime == null
                      ? 'Select alarm time'
                      : DateFormat('MMM d, yyyy • h:mm a')
                            .format(_reminderTime!),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickAlarmTime,
              ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveReminder,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_isSaving ? 'Saving...' : 'Save Reminder'),
            ),
          ],
        ),
      ),
    );
  }
}
