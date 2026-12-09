import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/study_timer_service.dart';

class StudyTimerScreen extends StatefulWidget {
  const StudyTimerScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  final String groupId;
  final String groupName;

  @override
  State<StudyTimerScreen> createState() => _StudyTimerScreenState();
}

class _StudyTimerScreenState extends State<StudyTimerScreen> {
  final StudyTimerService _service = StudyTimerService();

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _timerStream;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _groupStream;

  Timer? _ticker;
  bool _busy = false;

  @override
  void initState() {
    super.initState();

    _timerStream = _service.watchTimer(widget.groupId);

    _groupStream = FirebaseFirestore.instance
        .collection('study_groups')
        .doc(widget.groupId)
        .snapshots(includeMetadataChanges: true);

    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remaining.toString().padLeft(2, '0')}';
  }

  String _statusLabel(StudyTimerStatus status) {
    switch (status) {
      case StudyTimerStatus.idle:
        return 'Ready to focus';
      case StudyTimerStatus.running:
        return 'Focus session in progress';
      case StudyTimerStatus.paused:
        return 'Session paused';
      case StudyTimerStatus.completed:
        return 'Focus session completed!';
    }
  }

  Future<void> _performAction(Future<void> Function() action) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await action();
    } catch (error) {
      if (!mounted) return;

      String message = 'Unable to update the timer.';

      if (error is FirebaseException) {
        if (error.code == 'permission-denied') {
          message = 'You do not have permission to control this timer.';
        } else if (error.code == 'unavailable') {
          message = 'Connection unavailable. Please try again.';
        }
      } else if (error is StateError) {
        message = error.message;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _buildControls(StudyTimerStatus status, bool enabled) {
    final canControl = enabled && !_busy;

    return Column(
      children: [
        if (status == StudyTimerStatus.idle ||
            status == StudyTimerStatus.completed)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: canControl
                  ? () => _performAction(
                      () => _service.startTimer(widget.groupId),
                    )
                  : null,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start Focus Session'),
            ),
          ),
        if (status == StudyTimerStatus.running)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: canControl
                  ? () => _performAction(
                      () => _service.pauseTimer(widget.groupId),
                    )
                  : null,
              icon: const Icon(Icons.pause),
              label: const Text('Pause'),
            ),
          ),
        if (status == StudyTimerStatus.paused)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: canControl
                  ? () => _performAction(
                      () => _service.resumeTimer(widget.groupId),
                    )
                  : null,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Resume'),
            ),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: canControl && status != StudyTimerStatus.idle
                ? () =>
                      _performAction(() => _service.resetTimer(widget.groupId))
                : null,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset Timer'),
          ),
        ),
        if (_busy) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
        ],
      ],
    );
  }

  Widget _buildTimer(
    StudyTimerState timer,
    bool isCreator,
    bool isFromCache,
    bool hasPendingWrites,
  ) {
    final now = DateTime.now();
    final remaining = timer.remainingAt(now);
    final status = timer.effectiveStatus(now);

    final awaitingTimestamp =
        timer.status == StudyTimerStatus.running && timer.startedAt == null;

    final confirmed = !isFromCache && !hasPendingWrites && !awaitingTimestamp;

    final progress = timer.durationSeconds > 0
        ? (remaining / timer.durationSeconds).clamp(0.0, 1.0).toDouble()
        : 0.0;

    final colors = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.groupName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Study together. Stay focused.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Center(
            child: Chip(
              avatar: Icon(
                isCreator
                    ? Icons.admin_panel_settings_outlined
                    : Icons.people_outline,
                size: 18,
              ),
              label: Text(isCreator ? 'Group Creator' : 'Group Member'),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    _statusLabel(status),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 28),
                  Center(
                    child: SizedBox(
                      width: 220,
                      height: 220,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 10,
                              backgroundColor: colors.primaryContainer,
                              color: colors.primary,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatTime(remaining),
                                style: TextStyle(
                                  fontSize: 46,
                                  fontWeight: FontWeight.bold,
                                  color: colors.primary,
                                ),
                              ),
                              const Text('Remaining time'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (isCreator)
                    _buildControls(status, confirmed)
                  else
                    const Text(
                      'The group creator controls the timer. '
                      'Your countdown follows the shared session.',
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                confirmed
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
                color: confirmed ? Colors.green : Colors.orange,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  confirmed
                      ? 'Shared timer state confirmed'
                      : 'Waiting for server confirmation',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'The countdown is calculated from shared timestamps. '
            'Your session can continue when you leave this screen.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _message(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shared Study Timer')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _groupStream,
        builder: (context, groupSnapshot) {
          if (groupSnapshot.hasError) {
            return _message('Unable to verify group access.');
          }

          if (!groupSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final group = groupSnapshot.data!.data();

          if (group == null) {
            return _message('This group no longer exists.');
          }

          final userId = FirebaseAuth.instance.currentUser?.uid;

          final members = List<String>.from(
            group['memberIds'] as List<dynamic>? ?? [],
          );

          if (userId == null || !members.contains(userId)) {
            return _message('You must be a group member to access the timer.');
          }

          final isCreator = group['createdBy'] == userId;

          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _timerStream,
            builder: (context, timerSnapshot) {
              if (timerSnapshot.hasError) {
                return _message(
                  'Unable to access the shared timer. '
                  'Check your connection and group permissions.',
                );
              }

              if (!timerSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final document = timerSnapshot.data!;

              final timer = StudyTimerState.fromMap(document.data());

              return _buildTimer(
                timer,
                isCreator,
                document.metadata.isFromCache ||
                    groupSnapshot.data!.metadata.isFromCache,
                document.metadata.hasPendingWrites ||
                    groupSnapshot.data!.metadata.hasPendingWrites,
              );
            },
          );
        },
      ),
    );
  }
}
