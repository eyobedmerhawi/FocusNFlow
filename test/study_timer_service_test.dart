import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:focus_n_flow/services/study_timer_service.dart';

void main() {
  final start = DateTime.utc(2026, 12, 8, 18);

  StudyTimerState runningTimer({int remainingSeconds = 1500}) {
    return StudyTimerState(
      status: StudyTimerStatus.running,
      durationSeconds: 1500,
      remainingSeconds: remainingSeconds,
      startedAt: start,
    );
  }

  group('Shared Study Timer', () {
    test('01 - Initial timer is idle with 25 minutes', () {
      final timer = StudyTimerState.initial();

      expect(timer.status, StudyTimerStatus.idle);
      expect(timer.durationSeconds, 1500);
      expect(timer.remainingAt(start), 1500);
    });

    test('02 - Running timer subtracts elapsed time', () {
      final timer = runningTimer();

      expect(timer.remainingAt(start.add(const Duration(seconds: 60))), 1440);
    });

    test('03 - Paused timer preserves remaining time', () {
      const timer = StudyTimerState(
        status: StudyTimerStatus.paused,
        durationSeconds: 1500,
        remainingSeconds: 1200,
      );

      expect(timer.remainingAt(start.add(const Duration(minutes: 10))), 1200);
    });

    test('04 - Resumed timer uses saved remaining time', () {
      final timer = runningTimer(remainingSeconds: 1200);

      expect(timer.remainingAt(start.add(const Duration(seconds: 30))), 1170);
    });

    test('05 - Timer reaches zero at expiration', () {
      final timer = runningTimer();

      expect(timer.remainingAt(start.add(const Duration(minutes: 25))), 0);
    });

    test('06 - Timer never becomes negative', () {
      final timer = runningTimer();

      expect(timer.remainingAt(start.add(const Duration(hours: 2))), 0);
    });

    test('07 - Expired timer reports completed status', () {
      final timer = runningTimer();

      expect(
        timer.effectiveStatus(start.add(const Duration(minutes: 25))),
        StudyTimerStatus.completed,
      );
    });

    test('08 - Active timer reports running status', () {
      final timer = runningTimer();

      expect(
        timer.effectiveStatus(start.add(const Duration(minutes: 5))),
        StudyTimerStatus.running,
      );
    });

    test('09 - Earlier device clock cannot increase duration', () {
      final timer = runningTimer();

      expect(
        timer.remainingAt(start.subtract(const Duration(seconds: 10))),
        1500,
      );
    });

    test('10 - Missing document restores initial state', () {
      final timer = StudyTimerState.fromMap(null);

      expect(timer.status, StudyTimerStatus.idle);
      expect(timer.remainingSeconds, 1500);
    });

    test('11 - Firestore state restores running countdown', () {
      final timer = StudyTimerState.fromMap({
        'status': 'running',
        'durationSeconds': 1500,
        'remainingSeconds': 1500,
        'startedAt': Timestamp.fromDate(start),
        'updatedAt': Timestamp.fromDate(start),
      });

      expect(timer.remainingAt(start.add(const Duration(minutes: 5))), 1200);
    });

    test('12 - Pending server timestamp preserves remaining time', () {
      const timer = StudyTimerState(
        status: StudyTimerStatus.running,
        durationSeconds: 1500,
        remainingSeconds: 1500,
        startedAt: null,
      );

      expect(timer.remainingAt(start), 1500);
    });

    test('13 - Identical shared state produces identical countdown', () {
      final deviceOne = runningTimer();
      final deviceTwo = runningTimer();

      final now = start.add(const Duration(seconds: 120));

      expect(deviceOne.remainingAt(now), deviceTwo.remainingAt(now));
    });

    test('14 - One-second clock difference is reflected correctly', () {
      final timer = runningTimer();

      final deviceOneTime = start.add(const Duration(seconds: 120));

      final deviceTwoTime = start.add(const Duration(seconds: 121));

      final difference =
          (timer.remainingAt(deviceOneTime) - timer.remainingAt(deviceTwoTime))
              .abs();

      expect(difference, 1);
    });
  });
}


