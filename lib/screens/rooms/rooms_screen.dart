
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/firestore_service.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final Set<String> _busyRoomIds = <String>{};

  bool _creatingRoom = false;

  String? get _currentUserId => FirebaseAuth.instance.currentUser?.uid;

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  String _errorMessage(Object error) {
    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'Permission denied. Check your room access.';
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

  Future<void> _showCreateRoomDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Create Study Room'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      maxLength: 80,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Room name',
                        hintText: 'Example: Algorithms Study Room',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final name = value?.trim() ?? '';

                        if (name.isEmpty) {
                          return 'Please enter a room name.';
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
                        hintText: 'What will you study?',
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
                    Navigator.pop(dialogContext);
                    _createRoom(
                      name: nameController.text.trim(),
                      description: descriptionController.text.trim(),
                    );
                  }
                },
                child: const Text('Create'),
              ),
            ],
          );
        },
      );
    } finally {
      // Allow the dialog's exit animation to finish before disposal.
      await Future<void>.delayed(
        const Duration(milliseconds: 300),
      );
      nameController.dispose();
      descriptionController.dispose();
    }
  }

  Future<void> _createRoom({
    required String name,
    required String description,
  }) async {
    if (_creatingRoom) return;

    setState(() => _creatingRoom = true);

    try {
      await _firestoreService.createStudyRoom(
        name: name,
        description: description,
      );

      _showMessage('Study room created successfully!');
    } catch (error) {
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _creatingRoom = false);
      }
    }
  }

  Future<void> _changeMembership({
    required String roomId,
    required bool isMember,
  }) async {
    if (_busyRoomIds.contains(roomId)) return;

    setState(() => _busyRoomIds.add(roomId));

    try {
      if (isMember) {
        await _firestoreService.leaveStudyRoom(roomId);
        _showMessage('You left the study room.');
      } else {
        await _firestoreService.joinStudyRoom(roomId);
        _showMessage('You joined the study room!');
      }
    } catch (error) {
      _showMessage(_errorMessage(error));
    } finally {
      if (mounted) {
        setState(() => _busyRoomIds.remove(roomId));
      }
    }
  }

  Widget _buildRoomCard(
    QueryDocumentSnapshot<Map<String, dynamic>> room,
  ) {
    final data = room.data();

    final name = data['name'] as String? ?? 'Unnamed Room';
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
    final isBusy = _busyRoomIds.contains(room.id);

    String buttonLabel;

    if (isCreator) {
      buttonLabel = 'Owner';
    } else if (isMember) {
      buttonLabel = 'Leave';
    } else if (isFull) {
      buttonLabel = 'Room Full';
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
                  Icons.meeting_room_outlined,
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
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                else
                  FilledButton.tonal(
                    onPressed: isCreator || (!isMember && isFull)
                        ? null
                        : () => _changeMembership(
                              roomId: room.id,
                              isMember: isMember,
                            ),
                    child: Text(buttonLabel),
                  ),
              ],
            ),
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
                  'Study Rooms',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              FilledButton.icon(
                onPressed: _creatingRoom
                    ? null
                    : _showCreateRoomDialog,
                icon: _creatingRoom
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.add),
                label: const Text('Create'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Create a study room or join others to study together.',
          ),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _firestoreService.watchStudyRooms(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load study rooms.\n'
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

                final rooms = snapshot.data!.docs;

                if (rooms.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.meeting_room_outlined,
                          size: 64,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No study rooms yet.',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Create the first study room!',
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: rooms.length,
                  itemBuilder: (context, index) {
                    return _buildRoomCard(rooms[index]);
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
