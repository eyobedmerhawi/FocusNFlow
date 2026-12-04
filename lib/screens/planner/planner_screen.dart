
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/firestore_service.dart';
import '../../services/study_plan_service.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final StudyPlanService _studyPlanService = StudyPlanService();

  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());

  DateTime get _weekStart {
    return _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - 1),
    );
  }

  String _dateLabel(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  DateTime? _taskDueDate(Map<String, dynamic> task) {
    final value = task['dueAt'];

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  bool _sameDay(DateTime first, DateTime second) {
    return DateUtils.isSameDay(first, second);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestoreService.watchMyTasks(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load your planner: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final tasks = snapshot.data!.docs
            .map((doc) => doc.data())
            .toList();

        final scheduledTasks = tasks.where((task) {
          return _taskDueDate(task) != null;
        }).toList();

        final selectedTasks = scheduledTasks.where((task) {
          return _sameDay(_taskDueDate(task)!, _selectedDate);
        }).toList();

        selectedTasks.sort((a, b) {
          return _taskDueDate(a)!.compareTo(_taskDueDate(b)!);
        });

        final completedCount = selectedTasks.where((task) {
          return task['completed'] == true;
        }).length;

        final unscheduledCount = tasks.where((task) {
          return _taskDueDate(task) == null &&
              task['completed'] != true;
        }).length;

        final recommendations =
            _studyPlanService.generateBaselinePlan(tasks);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Study Planner',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            const Text(
              'Organize your week using your task deadlines.',
            ),
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: () {
                    setState(() {
                      _selectedDate = _selectedDate.subtract(
                        const Duration(days: 7),
                      );
                    });
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '${_dateLabel(_weekStart)} - '
                  '${_dateLabel(_weekStart.add(const Duration(days: 6)))}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  tooltip: 'Next week',
                  onPressed: () {
                    setState(() {
                      _selectedDate = _selectedDate.add(
                        const Duration(days: 7),
                      );
                    });
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: List.generate(7, (index) {
                const weekdays = [
                  'Mon', 'Tue', 'Wed', 'Thu',
                  'Fri', 'Sat', 'Sun',
                ];

                final date = _weekStart.add(
                  Duration(days: index),
                );

                final selected = _sameDay(date, _selectedDate);

                final taskCount = scheduledTasks.where((task) {
                  return _sameDay(_taskDueDate(task)!, date);
                }).length;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          _selectedDate = date;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? colorScheme.primaryContainer
                              : colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              weekdays[index],
                              style: const TextStyle(fontSize: 11),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${date.day}',
                              style: TextStyle(
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            const SizedBox(height: 6),
                            CircleAvatar(
                              radius: 3,
                              backgroundColor: taskCount > 0
                                  ? colorScheme.primary
                                  : Colors.transparent,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),

            const SizedBox(height: 24),

            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _selectedDate = DateUtils.dateOnly(DateTime.now());
                });
              },
              icon: const Icon(Icons.today),
              label: const Text('Jump to Today'),
            ),

            const SizedBox(height: 24),

            Text(
              'Tasks for ${_dateLabel(_selectedDate)}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '$completedCount of ${selectedTasks.length} completed',
            ),
            const SizedBox(height: 12),

            if (selectedTasks.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No tasks scheduled for this day. '
                    'Add a due date to a task in the Tasks tab.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...selectedTasks.map((task) {
                final completed = task['completed'] == true;
                final dueDate = _taskDueDate(task)!;

                return Card(
                  child: ListTile(
                    leading: Icon(
                      completed
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: completed
                          ? Colors.green
                          : colorScheme.primary,
                    ),
                    title: Text(
                      (task['title'] as String?) ?? 'Untitled task',
                      style: TextStyle(
                        decoration: completed
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      'Due ${TimeOfDay.fromDateTime(dueDate).format(context)}',
                    ),
                    trailing: completed
                        ? const Icon(Icons.done)
                        : null,
                  ),
                );
              }),

            const SizedBox(height: 24),

            Card(
              child: ListTile(
                leading: const Icon(Icons.event_note),
                title: const Text('Unscheduled tasks'),
                subtitle: Text(
                  '$unscheduledCount pending tasks without due dates',
                ),
              ),
            ),

            const SizedBox(height: 32),

            Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Recommended Study Plan',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            const Text(
              'Baseline recommendations based on task deadlines. '
              'AI-powered recommendations will be added later.',
            ),

            const SizedBox(height: 16),

            if (recommendations.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No pending tasks to recommend. '
                    'Add a task to generate a study plan.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ...recommendations.asMap().entries.map((entry) {
                final index = entry.key;
                final recommendation = entry.value;

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 18,
                          child: Text('${index + 1}'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                recommendation.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(recommendation.reason),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.timer_outlined,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${recommendation.suggestedMinutes} '
                                    'minutes suggested',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}
