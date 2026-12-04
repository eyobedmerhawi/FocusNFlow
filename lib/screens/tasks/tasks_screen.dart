
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/firestore_service.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _tasksStream;

  final Set<String> _busyTaskIds = <String>{};
  bool _savingTask = false;

  @override
  void initState() {
    super.initState();
    _tasksStream = _firestoreService.watchMyTasks();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorMessage(Object error) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'Permission denied. Check your task access.';
      }
      if (error.code == 'unavailable') {
        return 'Unable to connect to Firestore.';
      }
    }

    if (error is ArgumentError || error is StateError) {
      return error.toString().replaceFirst(
        RegExp(r'^(Bad state|Invalid argument\(s\)):\s*'),
        '',
      );
    }

    return 'Something went wrong. Please try again.';
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$month/$day/${local.year}';
  }

  Future<void> _showTaskDialog({
    QueryDocumentSnapshot<Map<String, dynamic>>? task,
  }) async {
    if (_savingTask) return;

    final data = task?.data();
    final isEditing = task != null;

    final titleController = TextEditingController(
      text: data?['title'] as String? ?? '',
    );

    final descriptionController = TextEditingController(
      text: data?['description'] as String? ?? '',
    );

    final formKey = GlobalKey<FormState>();

    DateTime? selectedDueDate =
        (data?['dueAt'] as Timestamp?)?.toDate();

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                title: Text(
                  isEditing ? 'Edit Task' : 'Create Task',
                ),
                content: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: titleController,
                          autofocus: true,
                          maxLength: 120,
                          decoration: const InputDecoration(
                            labelText: 'Task title',
                            hintText: 'Example: Study for exam',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final title = value?.trim() ?? '';

                            if (title.isEmpty) {
                              return 'Please enter a task title.';
                            }

                            if (title.length > 120) {
                              return 'Maximum 120 characters.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: descriptionController,
                          maxLength: 1000,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Description (optional)',
                            hintText: 'Add details about your task',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                selectedDueDate == null
                                    ? 'No due date'
                                    : 'Due: ${_formatDate(selectedDueDate!)}',
                              ),
                            ),
                            IconButton(
                              tooltip: 'Choose due date',
                              icon: const Icon(
                                Icons.calendar_month_outlined,
                              ),
                              onPressed: () async {
                                final initialDate =
                                    selectedDueDate ?? DateTime.now();

                                final picked = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: initialDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                );

                                if (picked != null) {
                                  setDialogState(() {
                                    selectedDueDate = picked;
                                  });
                                }
                              },
                            ),
                            if (selectedDueDate != null)
                              IconButton(
                                tooltip: 'Remove due date',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  setDialogState(() {
                                    selectedDueDate = null;
                                  });
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (!formKey.currentState!.validate()) {
                        return;
                      }

                      final title = titleController.text.trim();
                      final description =
                          descriptionController.text.trim();
                      final dueAt = selectedDueDate;

                      Navigator.of(dialogContext).pop();

                      _saveTask(
                        taskId: task?.id,
                        title: title,
                        description: description,
                        dueAt: dueAt,
                      );
                    },
                    child: Text(
                      isEditing ? 'Save Changes' : 'Create',
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      await Future<void>.delayed(
        const Duration(milliseconds: 300),
      );

      titleController.dispose();
      descriptionController.dispose();
    }
  }

  Future<void> _saveTask({
    String? taskId,
    required String title,
    required String description,
    DateTime? dueAt,
  }) async {
    if (_savingTask) return;

    setState(() => _savingTask = true);

    if (taskId != null) {
      _busyTaskIds.add(taskId);
    }

    try {
      if (taskId == null) {
        await _firestoreService.createTask(
          title: title,
          description: description,
          dueAt: dueAt,
        );

        _showMessage('Task created successfully!');
      } else {
        await _firestoreService.updateTask(
          taskId: taskId,
          title: title,
          description: description,
          dueAt: dueAt,
        );

        _showMessage('Task updated successfully!');
      }
    } catch (error) {
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _savingTask = false;
          if (taskId != null) {
            _busyTaskIds.remove(taskId);
          }
        });
      }
    }
  }

  Future<void> _toggleCompleted({
    required String taskId,
    required bool completed,
  }) async {
    if (_busyTaskIds.contains(taskId)) return;

    setState(() => _busyTaskIds.add(taskId));

    try {
      await _firestoreService.setTaskCompleted(
        taskId: taskId,
        completed: completed,
      );

      _showMessage(
        completed
            ? 'Task completed!'
            : 'Task marked as pending.',
      );
    } catch (error) {
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _busyTaskIds.remove(taskId));
      }
    }
  }

  Future<void> _deleteTask({
    required String taskId,
    required String title,
  }) async {
    if (_busyTaskIds.contains(taskId)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text(
          'Delete "$title"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _busyTaskIds.add(taskId));

    try {
      await _firestoreService.deleteTask(taskId);
      _showMessage('Task deleted successfully!');
    } catch (error) {
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _busyTaskIds.remove(taskId));
      }
    }
  }

  Widget _buildTaskCard(
    QueryDocumentSnapshot<Map<String, dynamic>> task,
  ) {
    final data = task.data();

    final title = data['title'] as String? ?? 'Untitled task';
    final description = data['description'] as String? ?? '';
    final completed = data['completed'] as bool? ?? false;
    final dueAt = (data['dueAt'] as Timestamp?)?.toDate();

    final isBusy = _busyTaskIds.contains(task.id);
    final isOverdue = !completed &&
        dueAt != null &&
        DateTime(
          dueAt.year,
          dueAt.month,
          dueAt.day,
        ).isBefore(
          DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          ),
        );

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 6,
          horizontal: 8,
        ),
        child: Row(
          children: [
            Checkbox(
              value: completed,
              onChanged: isBusy
                  ? null
                  : (value) {
                      if (value == null) return;

                      _toggleCompleted(
                        taskId: task.id,
                        completed: value,
                      );
                    },
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: completed
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (dueAt != null) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          Icons.event_outlined,
                          size: 15,
                          color: isOverdue
                              ? Theme.of(context).colorScheme.error
                              : null,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Due ${_formatDate(dueAt)}'
                            '${isOverdue ? ' — Overdue' : ''}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isOverdue
                                  ? Theme.of(context).colorScheme.error
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Task actions',
              enabled: !isBusy && !_savingTask,
              onSelected: (value) {
                if (value == 'edit') {
                  _showTaskDialog(task: task);
                } else if (value == 'delete') {
                  _deleteTask(
                    taskId: task.id,
                    title: title,
                  );
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Text('Edit'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskSection({
    required String title,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> tasks,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '$title (${tasks.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (tasks.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              title == 'Pending'
                  ? 'No pending tasks.'
                  : 'No completed tasks.',
            ),
          )
        else
          ...tasks.map(_buildTaskCard),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'My Tasks',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              FilledButton.icon(
                onPressed: _savingTask
                    ? null
                    : () => _showTaskDialog(),
                icon: _savingTask
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Organize your study tasks and track your progress.',
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _tasksStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load tasks.\n'
                      '${_errorMessage(snapshot.error!)}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final tasks = snapshot.data!.docs.toList();

                tasks.sort((a, b) {
                  final aDue =
                      (a.data()['dueAt'] as Timestamp?)?.toDate();
                  final bDue =
                      (b.data()['dueAt'] as Timestamp?)?.toDate();

                  if (aDue == null && bDue == null) return 0;
                  if (aDue == null) return 1;
                  if (bDue == null) return -1;

                  return aDue.compareTo(bDue);
                });

                final pending = tasks.where((task) {
                  return task.data()['completed'] != true;
                }).toList();

                final completed = tasks.where((task) {
                  return task.data()['completed'] == true;
                }).toList();

                if (tasks.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.task_alt_outlined,
                          size: 64,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No tasks yet.',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text('Tap Add to create your first task.'),
                      ],
                    ),
                  );
                }

                return ListView(
                  children: [
                    _buildTaskSection(
                      title: 'Pending',
                      tasks: pending,
                    ),
                    const SizedBox(height: 12),
                    _buildTaskSection(
                      title: 'Completed',
                      tasks: completed,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
