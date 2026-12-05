import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../users/providers/auth_provider.dart';

import '../models/reminder.dart';
import '../providers/reminder_provider.dart';
import 'reminder_details_screen.dart';
import 'reminder_form_screen.dart';
import 'weekly_calendar_screen.dart';

class ReminderListScreen extends StatefulWidget {
  const ReminderListScreen({super.key});

  @override
  State<ReminderListScreen> createState() => _ReminderListScreenState();
}

class _ReminderListScreenState extends State<ReminderListScreen> {
  String _selectedCategory = 'all';

  static const List<String> _categories = [
    'all',
    'event',
    'appointment',
    'deadline',
  ];

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadReminders();
    });
  }

  Future<void> _loadReminders() async {
    final userId = context.read<AuthProvider>().user?.uid;

    if (userId == null) return;

    await context.read<ReminderProvider>().fetchReminders(userId);
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;

    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  Color _categoryColor(String type) {
    switch (type.toLowerCase()) {
      case 'event':
        return AppColors.event;
      case 'appointment':
        return AppColors.appointment;
      case 'deadline':
        return AppColors.deadline;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<ReminderProvider>();

    final userReminders = provider.reminders
        .where((r) => r.userId == auth.user?.uid)
        .toList();

    final filteredReminders = _selectedCategory == 'all'
        ? userReminders
        : userReminders
              .where((r) => r.type.toLowerCase() == _selectedCategory)
              .toList();

    return Scaffold(
      appBar: AppHeader(username: auth.username),
      drawer: AppDrawer(username: auth.username, email: auth.email),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'My Reminders',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_month),
                  tooltip: 'Weekly Calendar',
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WeeklyCalendarScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];

                return ChoiceChip(
                  label: Text(_capitalize(category)),
                  selected: _selectedCategory == category,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                );
              },
            ),
          ),
          if (provider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                provider.errorMessage!,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          Expanded(
            child: provider.isLoading && userReminders.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadReminders,
                    child: filteredReminders.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 100),
                              Icon(
                                Icons.event_note_outlined,
                                size: 64,
                                color: AppColors.textSecondary,
                              ),
                              SizedBox(height: 16),
                              Center(child: Text('No reminders found.')),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(12),
                            itemCount: filteredReminders.length,
                            itemBuilder: (context, index) {
                              final Reminder reminder =
                                  filteredReminders[index];

                              final color = _categoryColor(reminder.type);

                              return Card(
                                color: AppColors.surface,
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: color.withValues(
                                      alpha: 0.15,
                                    ),
                                    child: Icon(Icons.event, color: color),
                                  ),
                                  title: Text(
                                    reminder.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${_capitalize(reminder.type)}\n'
                                    '${DateFormat('MMM d, yyyy • h:mm a').format(reminder.timeInfo.toLocal())}',
                                  ),
                                  isThreeLine: true,
                                  trailing: Icon(
                                    reminder.reminderTime != null
                                        ? Icons.alarm
                                        : Icons.chevron_right,
                                    color: color,
                                  ),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ReminderDetailsScreen(
                                          eventId: reminder.eventId,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add Reminder',
        onPressed: provider.isLoading
            ? null
            : () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ReminderFormScreen()),
                );
              },
        child: const Icon(Icons.add),
      ),
    );
  }
}
