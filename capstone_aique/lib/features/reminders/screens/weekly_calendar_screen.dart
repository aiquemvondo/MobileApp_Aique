import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../users/providers/auth_provider.dart';

import '../providers/reminder_provider.dart';
import 'reminder_details_screen.dart';
import 'reminder_form_screen.dart';

class WeeklyCalendarScreen extends StatefulWidget {
  const WeeklyCalendarScreen({super.key});

  @override
  State<WeeklyCalendarScreen> createState() => _WeeklyCalendarScreenState();
}

class _WeeklyCalendarScreenState extends State<WeeklyCalendarScreen> {
  late DateTime _selectedDate;

  static const List<String> _weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    _selectedDate = DateTime(now.year, now.month, now.day);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadReminders();
    });
  }

  Future<void> _loadReminders() async {
    final userId = context.read<AuthProvider>().user?.uid;

    if (userId == null) return;

    await context.read<ReminderProvider>().fetchReminders(userId);
  }

  List<DateTime> _currentWeekDays(DateTime anchor) {
    final monday = DateTime(
      anchor.year,
      anchor.month,
      anchor.day - anchor.weekday + DateTime.monday,
    );

    return List.generate(
      7,
      (index) => DateTime(monday.year, monday.month, monday.day + index),
    );
  }

  void _changeWeek(int direction) {
    setState(() {
      _selectedDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day + (7 * direction),
      );
    });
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

    final weekDays = _currentWeekDays(_selectedDate);

    final dayReminders = provider
        .getRemindersForDay(_selectedDate)
        .where((r) => r.userId == auth.user?.uid)
        .toList();

    return Scaffold(
      appBar: AppHeader(username: auth.username),
      drawer: AppDrawer(username: auth.username, email: auth.email),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                BackButton(),
                Text(
                  'Weekly Calendar',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Previous Week',
                onPressed: () => _changeWeek(-1),
              ),
              Text(
                DateFormat.yMMMM().format(_selectedDate),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Next Week',
                onPressed: () => _changeWeek(1),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(
              children: weekDays.map((day) {
                final isSelected = DateUtils.isSameDay(day, _selectedDate);

                final count = provider
                    .getRemindersForDay(day)
                    .where((r) => r.userId == auth.user?.uid)
                    .length;

                final textColor = isSelected
                    ? Colors.white
                    : AppColors.textPrimary;

                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _selectedDate = day);
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _weekdayLabels[day.weekday - 1],
                            style: TextStyle(fontSize: 12, color: textColor),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            count > 0 ? '$count' : '·',
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.secondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          if (provider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                provider.errorMessage!,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          Expanded(
            child: provider.isLoading && provider.reminders.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : dayReminders.isEmpty
                ? const Center(
                    child: Text('No reminders scheduled for this day.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: dayReminders.length,
                    itemBuilder: (context, index) {
                      final reminder = dayReminders[index];

                      return Card(
                        color: AppColors.surface,
                        child: ListTile(
                          leading: Icon(
                            Icons.event,
                            color: _categoryColor(reminder.type),
                          ),
                          title: Text(reminder.title),
                          subtitle: Text(
                            '${DateFormat.jm().format(reminder.timeInfo.toLocal())}\n'
                            '${reminder.location}',
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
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
