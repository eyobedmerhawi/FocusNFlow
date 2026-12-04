
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  FirestoreService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  User get _currentUser {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('You must be signed in.');
    }

    return user;
  }

  // USER PROFILES

  Future<void> createUserProfile() async {
    final user = _currentUser;
    final userRef = _firestore.collection('users').doc(user.uid);

    final existingProfile = await userRef.get();

    if (existingProfile.exists) {
      return;
    }

    await userRef.set({
      'displayName': user.displayName ?? '',
      'email': user.email ?? '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    final user = _currentUser;

    final snapshot =
        await _firestore.collection('users').doc(user.uid).get();

    return snapshot.data();
  }

  // TASKS

  String _validateTaskTitle(String title) {
    final trimmedTitle = title.trim();

    if (trimmedTitle.isEmpty || trimmedTitle.length > 120) {
      throw ArgumentError(
        'Task title must be between 1 and 120 characters.',
      );
    }

    return trimmedTitle;
  }

  String _validateTaskDescription(String description) {
    final trimmedDescription = description.trim();

    if (trimmedDescription.length > 1000) {
      throw ArgumentError(
        'Task description cannot exceed 1000 characters.',
      );
    }

    return trimmedDescription;
  }

  Future<String> createTask({
    required String title,
    String? description,
    DateTime? dueAt,
  }) async {
    final user = _currentUser;

    final taskData = <String, dynamic>{
      'userId': user.uid,
      'title': _validateTaskTitle(title),
      'completed': false,
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (description != null) {
      taskData['description'] =
          _validateTaskDescription(description);
    }

    if (dueAt != null) {
      taskData['dueAt'] = Timestamp.fromDate(dueAt);
    }

    final taskRef =
        await _firestore.collection('tasks').add(taskData);

    return taskRef.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMyTasks() {
    final user = _currentUser;

    return _firestore
        .collection('tasks')
        .where('userId', isEqualTo: user.uid)
        .snapshots();
  }

  Future<void> updateTask({
    required String taskId,
    required String title,
    String description = '',
    DateTime? dueAt,
  }) async {
    final user = _currentUser;

    if (taskId.trim().isEmpty) {
      throw ArgumentError('Task ID cannot be empty.');
    }

    final taskRef = _firestore.collection('tasks').doc(taskId);

    final snapshot = await taskRef.get();

    if (!snapshot.exists) {
      throw StateError('This task no longer exists.');
    }

    if (snapshot.data()?['userId'] != user.uid) {
      throw StateError('You cannot edit another user\'s task.');
    }

    await taskRef.update({
      'title': _validateTaskTitle(title),
      'description': _validateTaskDescription(description),
      'dueAt': dueAt == null
          ? FieldValue.delete()
          : Timestamp.fromDate(dueAt),
    });
  }

  Future<void> setTaskCompleted({
    required String taskId,
    required bool completed,
  }) async {
    _currentUser;

    await _firestore.collection('tasks').doc(taskId).update({
      'completed': completed,
    });
  }

  Future<void> deleteTask(String taskId) async {
    _currentUser;

    await _firestore.collection('tasks').doc(taskId).delete();
  }

  // STUDY ROOMS

  Future<String> createStudyRoom({
    required String name,
    String description = '',
  }) async {
    final user = _currentUser;
    final trimmedName = name.trim();

    if (trimmedName.isEmpty || trimmedName.length > 80) {
      throw ArgumentError(
        'Room name must be between 1 and 80 characters.',
      );
    }

    final roomRef = await _firestore.collection('study_rooms').add({
      'name': trimmedName,
      'description': description.trim(),
      'createdBy': user.uid,
      'memberIds': [user.uid],
      'memberCount': 1,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return roomRef.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchStudyRooms() {
    _currentUser;

    return _firestore.collection('study_rooms').snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchStudyRoom(
    String roomId,
  ) {
    _currentUser;

    return _firestore.collection('study_rooms').doc(roomId).snapshots();
  }

  Future<void> joinStudyRoom(String roomId) async {
    final user = _currentUser;
    final roomRef = _firestore.collection('study_rooms').doc(roomId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(roomRef);

      if (!snapshot.exists) {
        throw StateError('This study room no longer exists.');
      }

      final data = snapshot.data()!;
      final members = List<String>.from(
        data['memberIds'] as List<dynamic>? ?? [],
      );

      if (members.contains(user.uid)) {
        return;
      }

      members.add(user.uid);

      transaction.update(roomRef, {
        'memberIds': members,
        'memberCount': members.length,
      });
    });
  }

  Future<void> leaveStudyRoom(String roomId) async {
    final user = _currentUser;
    final roomRef = _firestore.collection('study_rooms').doc(roomId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(roomRef);

      if (!snapshot.exists) {
        throw StateError('This study room no longer exists.');
      }

      final data = snapshot.data()!;
      final members = List<String>.from(
        data['memberIds'] as List<dynamic>? ?? [],
      );

      if (!members.contains(user.uid)) {
        return;
      }

      final creatorId = data['createdBy'] as String?;

      if (creatorId == user.uid) {
        throw StateError(
          'The room creator cannot leave their own room.',
        );
      }

      members.remove(user.uid);

      transaction.update(roomRef, {
        'memberIds': members,
        'memberCount': members.length,
      });
    });
  }

  // STUDY GROUPS

  Future<String> createStudyGroup({
    required String name,
    String description = '',
  }) async {
    final user = _currentUser;
    final trimmedName = name.trim();
    final trimmedDescription = description.trim();

    if (trimmedName.isEmpty || trimmedName.length > 80) {
      throw ArgumentError(
        'Group name must be between 1 and 80 characters.',
      );
    }

    if (trimmedDescription.length > 500) {
      throw ArgumentError(
        'Group description cannot exceed 500 characters.',
      );
    }

    final groupRef = await _firestore.collection('study_groups').add({
      'name': trimmedName,
      'description': trimmedDescription,
      'createdBy': user.uid,
      'memberIds': [user.uid],
      'memberCount': 1,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return groupRef.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchStudyGroups() {
    _currentUser;

    return _firestore.collection('study_groups').snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchStudyGroup(
    String groupId,
  ) {
    _currentUser;

    return _firestore.collection('study_groups').doc(groupId).snapshots();
  }

  Future<void> joinStudyGroup(String groupId) async {
    final user = _currentUser;
    final groupRef = _firestore.collection('study_groups').doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(groupRef);

      if (!snapshot.exists) {
        throw StateError('This study group no longer exists.');
      }

      final data = snapshot.data()!;
      final members = List<String>.from(
        data['memberIds'] as List<dynamic>? ?? [],
      );

      if (members.contains(user.uid)) {
        return;
      }

      if (members.length >= 50) {
        throw StateError('This study group is full.');
      }

      members.add(user.uid);

      transaction.update(groupRef, {
        'memberIds': members,
        'memberCount': members.length,
      });
    });
  }

  Future<void> leaveStudyGroup(String groupId) async {
    final user = _currentUser;
    final groupRef = _firestore.collection('study_groups').doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(groupRef);

      if (!snapshot.exists) {
        throw StateError('This study group no longer exists.');
      }

      final data = snapshot.data()!;
      final members = List<String>.from(
        data['memberIds'] as List<dynamic>? ?? [],
      );

      if (!members.contains(user.uid)) {
        return;
      }

      if (data['createdBy'] == user.uid) {
        throw StateError(
          'The group creator cannot leave their own group.',
        );
      }

      members.remove(user.uid);

      transaction.update(groupRef, {
        'memberIds': members,
        'memberCount': members.length,
      });
    });
  }
}
