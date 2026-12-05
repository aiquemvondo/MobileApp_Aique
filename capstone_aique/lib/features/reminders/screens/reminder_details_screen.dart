import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../users/providers/auth_provider.dart';

import '../models/reminder.dart';
import '../providers/reminder_provider.dart';
import 'reminder_form_screen.dart';

class ReminderDetailsScreen extends StatelessWidget {
  final String eventId;

  const ReminderDetailsScreen({super.key, required this.eventId});

  String _capitalize(String value) {
    if (value.isEmpty) return value;

    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  String _formatDateTime(DateTime date) {
    return DateFormat('MMMM d, yyyy • h:mm a').format(date.toLocal());
  }

  Future<void> _confirmAndDelete(
    BuildContext context,
    Reminder reminder,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Reminder'),
        content: Text('Are you sure you want to delete "${reminder.title}"?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final userId = context.read<AuthProvider>().user?.uid;

    if (userId == null) return;

    final provider = context.read<ReminderProvider>();

    final success = await provider.deleteReminder(reminder.eventId, userId);

    if (!context.mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder deleted successfully.')),
      );

      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Unable to delete reminder.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<ReminderProvider>();

    Reminder? reminder;

    for (final item in provider.reminders) {
      if (item.eventId == eventId && item.userId == auth.user?.uid) {
        reminder = item;
        break;
      }
    }

    final current = reminder;

    return Scaffold(
      appBar: AppHeader(username: auth.username),
      drawer: AppDrawer(username: auth.username, email: auth.email),
      body: current == null
          ? const Column(
              children: [
                Align(alignment: Alignment.centerLeft, child: BackButton()),
                Expanded(child: Center(child: Text('Reminder not found.'))),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Row(
                  children: [
                    BackButton(),
                    Text(
                      'Reminder Details',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  color: AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _capitalize(current.type),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          current.title,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const Divider(height: 32),
                        ListTile(
                          leading: const Icon(Icons.category),
                          title: const Text('Type'),
                          subtitle: Text(_capitalize(current.type)),
                        ),
                        ListTile(
                          leading: const Icon(Icons.schedule),
                          title: const Text('Date & Time'),
                          subtitle: Text(_formatDateTime(current.timeInfo)),
                        ),
                        ListTile(
                          leading: const Icon(Icons.location_on),
                          title: const Text('Location'),
                          subtitle: Text(current.location),
                        ),
                        ListTile(
                          leading: Icon(
                            current.reminderTime != null
                                ? Icons.alarm_on
                                : Icons.alarm_off,
                          ),
                          title: const Text('Alarm'),
                          subtitle: Text(
                            current.reminderTime == null
                                ? 'Disabled'
                                : _formatDateTime(current.reminderTime!),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit Reminder'),
                  onPressed: provider.isLoading
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ReminderFormScreen(existingReminder: current),
                            ),
                          );
                        },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete Reminder'),
                  onPressed: provider.isLoading
                      ? null
                      : () => _confirmAndDelete(context, current),
                ),
              ],
            ),
    );
  }
}
