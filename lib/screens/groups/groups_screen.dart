import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/firestore_service.dart';
import 'study_timer_screen.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _groupsStream;

  final Set<String> _busyGroupIds = <String>{};
  bool _creatingGroup = false;

  String? get _currentUserId => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _groupsStream = _firestoreService.watchStudyGroups();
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
        return 'Permission denied. Check your group access.';
      }

      if (error.code == 'unavailable') {
        return 'Unable to connect to Firestore. Try again.';
      }
    }

    if (error is StateError || error is ArgumentError) {
      return error.toString().replaceFirst(
        RegExp(r'^(Bad state|Invalid argument\(s\)):\s*'),
        '',
      );
    }

    return 'Something went wrong. Please try again.';
  }

  Future<void> _showCreateGroupDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Create Study Group'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    autofocus: true,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Group name',
                      hintText: 'Example: Computer Science Group',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final name = value?.trim() ?? '';

                      if (name.isEmpty) {
                        return 'Please enter a group name.';
                      }

                      if (name.length > 80) {
                        return 'Maximum 80 characters.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descriptionController,
                    maxLength: 500,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                      hintText: 'What will your group study?',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  final name = nameController.text.trim();
                  final description = descriptionController.text.trim();

                  Navigator.pop(dialogContext);

                  _createGroup(name: name, description: description);
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      );
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 300));

      nameController.dispose();
      descriptionController.dispose();
    }
  }

  Future<void> _createGroup({
    required String name,
    required String description,
  }) async {
    if (_creatingGroup) return;

    setState(() => _creatingGroup = true);

    try {
      await _firestoreService.createStudyGroup(
        name: name,
        description: description,
      );

      _showMessage('Study group created successfully!');
    } catch (error) {
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _creatingGroup = false);
      }
    }
  }

  Future<void> _changeMembership({
    required String groupId,
    required bool isMember,
  }) async {
    if (_busyGroupIds.contains(groupId)) return;

    setState(() => _busyGroupIds.add(groupId));

    try {
      if (isMember) {
        await _firestoreService.leaveStudyGroup(groupId);
        _showMessage('You left the study group.');
      } else {
        await _firestoreService.joinStudyGroup(groupId);
        _showMessage('You joined the study group!');
      }
    } catch (error) {
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _busyGroupIds.remove(groupId));
      }
    }
  }

  Widget _buildGroupCard(QueryDocumentSnapshot<Map<String, dynamic>> group) {
    final data = group.data();

    final name = data['name'] as String? ?? 'Unnamed Group';
    final description = data['description'] as String? ?? '';
    final createdBy = data['createdBy'] as String? ?? '';

    final memberIds = List<String>.from(
      data['memberIds'] as List<dynamic>? ?? [],
    );

    final memberCount = memberIds.length;
    final userId = _currentUserId;

    final isMember = userId != null && memberIds.contains(userId);
    final isCreator = userId != null && createdBy == userId;
    final isFull = memberCount >= 50;
    final isBusy = _busyGroupIds.contains(group.id);

    String buttonLabel;

    if (isCreator) {
      buttonLabel = 'Owner';
    } else if (isMember) {
      buttonLabel = 'Leave';
    } else if (isFull) {
      buttonLabel = 'Group Full';
    } else {
      buttonLabel = 'Join';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.groups_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (isCreator)
                  const Chip(
                    label: Text('Creator'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(description),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.people_outline, size: 18),
                const SizedBox(width: 6),
                Text('$memberCount / 50 members'),
                const Spacer(),
                if (isBusy)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  FilledButton.tonal(
                    onPressed: isCreator || (!isMember && isFull)
                        ? null
                        : () => _changeMembership(
                            groupId: group.id,
                            isMember: isMember,
                          ),
                    child: Text(buttonLabel),
                  ),
              ],
            ),
            if (isMember) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isBusy
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StudyTimerScreen(
                              groupId: group.id,
                              groupName: name,
                            ),
                          ),
                        ),
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Shared Study Timer'),
                ),
              ),
            ],
          ],
        ),
      ),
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
                  'Study Groups',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              FilledButton.icon(
                onPressed: _creatingGroup ? null : _showCreateGroupDialog,
                icon: _creatingGroup
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add),
                label: const Text('Create'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Create a study group or join classmates to study together.',
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _groupsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load study groups.\n'
                      '${_errorMessage(snapshot.error!)}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final groups = snapshot.data!.docs;

                if (groups.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.groups_outlined, size: 64),
                        SizedBox(height: 12),
                        Text(
                          'No study groups yet.',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text('Create the first study group!'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    return _buildGroupCard(groups[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
