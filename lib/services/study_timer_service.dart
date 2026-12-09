import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum StudyTimerStatus { idle, running, paused, completed }

class StudyTimerState {
  const StudyTimerState({
    required this.status,
    required this.durationSeconds,
    required this.remainingSeconds,
    this.startedAt,
    this.updatedAt,
  });

  static const int defaultDuration = 25 * 60;

  final StudyTimerStatus status;
  final int durationSeconds;
  final int remainingSeconds;
  final DateTime? startedAt;
  final DateTime? updatedAt;

  factory StudyTimerState.initial() {
    return const StudyTimerState(
      status: StudyTimerStatus.idle,
      durationSeconds: defaultDuration,
      remainingSeconds: defaultDuration,
    );
  }

  factory StudyTimerState.fromMap(Map<String, dynamic>? data) {
    if (data == null) {
      return StudyTimerState.initial();
    }

    final statusName = data['status'] as String?;

    final status = StudyTimerStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => StudyTimerStatus.idle,
    );

    return StudyTimerState(
      status: status,
      durationSeconds: data['durationSeconds'] as int? ?? defaultDuration,
      remainingSeconds: data['remainingSeconds'] as int? ?? defaultDuration,
      startedAt: (data['startedAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  int remainingAt(DateTime now) {
    if (status != StudyTimerStatus.running || startedAt == null) {
      return remainingSeconds.clamp(0, durationSeconds).toInt();
    }

    final elapsed = now
        .difference(startedAt!)
        .inSeconds
        .clamp(0, durationSeconds)
        .toInt();

    return (remainingSeconds - elapsed).clamp(0, durationSeconds).toInt();
  }

  StudyTimerStatus effectiveStatus(DateTime now) {
    if (status == StudyTimerStatus.running && remainingAt(now) == 0) {
      return StudyTimerStatus.completed;
    }

    return status;
  }
}

class StudyTimerService {
  StudyTimerService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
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

  DocumentReference<Map<String, dynamic>> _groupRef(String groupId) {
    if (groupId.trim().isEmpty) {
      throw ArgumentError('Group ID cannot be empty.');
    }

    return _firestore.collection('study_groups').doc(groupId);
  }

  DocumentReference<Map<String, dynamic>> _timerRef(String groupId) {
    return _groupRef(groupId).collection('timers').doc('shared');
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchTimer(String groupId) {
    _currentUser;

    return _timerRef(groupId).snapshots(includeMetadataChanges: true);
  }

  Future<void> _updateTimer(
    String groupId,
    Map<String, dynamic> Function(StudyTimerState state, DateTime now) update,
  ) async {
    final user = _currentUser;
    final groupRef = _groupRef(groupId);
    final timerRef = _timerRef(groupId);

    await _firestore.runTransaction((transaction) async {
      final groupSnapshot = await transaction.get(groupRef);

      if (!groupSnapshot.exists) {
        throw StateError('This study group no longer exists.');
      }

      final groupData = groupSnapshot.data()!;

      final memberIds = List<String>.from(
        groupData['memberIds'] as List<dynamic>? ?? [],
      );

      if (!memberIds.contains(user.uid)) {
        throw StateError('You must be a member of this study group.');
      }

      if (groupData['createdBy'] != user.uid) {
        throw StateError('Only the group creator can control the timer.');
      }

      final timerSnapshot = await transaction.get(timerRef);

      final state = StudyTimerState.fromMap(timerSnapshot.data());

      final nextState = update(state, DateTime.now());

      transaction.set(timerRef, {
        ...nextState,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> startTimer(String groupId) async {
    await _updateTimer(groupId, (state, now) {
      final status = state.effectiveStatus(now);

      if (status == StudyTimerStatus.running) {
        throw StateError('The timer is already running.');
      }

      if (status == StudyTimerStatus.paused) {
        throw StateError('Resume or reset the paused timer first.');
      }

      return {
        'status': StudyTimerStatus.running.name,
        'durationSeconds': StudyTimerState.defaultDuration,
        'remainingSeconds': StudyTimerState.defaultDuration,
        'startedAt': FieldValue.serverTimestamp(),
      };
    });
  }

  Future<void> pauseTimer(String groupId) async {
    await _updateTimer(groupId, (state, now) {
      if (state.effectiveStatus(now) != StudyTimerStatus.running) {
        throw StateError('The timer is not running.');
      }

      final remaining = state.remainingAt(now);

      return {
        'status': StudyTimerStatus.paused.name,
        'durationSeconds': state.durationSeconds,
        'remainingSeconds': remaining,
        'startedAt': null,
      };
    });
  }

  Future<void> resumeTimer(String groupId) async {
    await _updateTimer(groupId, (state, now) {
      if (state.status != StudyTimerStatus.paused ||
          state.remainingSeconds <= 0) {
        throw StateError('There is no paused timer to resume.');
      }

      return {
        'status': StudyTimerStatus.running.name,
        'durationSeconds': state.durationSeconds,
        'remainingSeconds': state.remainingSeconds,
        'startedAt': FieldValue.serverTimestamp(),
      };
    });
  }

  Future<void> resetTimer(String groupId) async {
    await _updateTimer(groupId, (state, now) {
      return {
        'status': StudyTimerStatus.idle.name,
        'durationSeconds': StudyTimerState.defaultDuration,
        'remainingSeconds': StudyTimerState.defaultDuration,
        'startedAt': null,
      };
    });
  }
}
