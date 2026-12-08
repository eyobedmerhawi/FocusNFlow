
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:focus_n_flow/services/study_plan_service.dart';

void main() {
  final service = StudyPlanService();
  final referenceDate = DateTime(2026, 12, 3, 12);

  Map<String, dynamic> task(
    String title, {
    DateTime? dueAt,
    bool completed = false,
  }) {
    return {
      'title': title,
      'completed': completed,
      if (dueAt != null) 'dueAt': Timestamp.fromDate(dueAt),
    };
  }

  test('Overdue tasks receive highest priority', () {
    final result = service.generateBaselinePlan(
      [
        task('Tomorrow', dueAt: DateTime(2026, 12, 4)),
        task('Overdue', dueAt: DateTime(2026, 12, 1)),
        task('Today', dueAt: DateTime(2026, 12, 3)),
      ],
      now: referenceDate,
    );

    expect(
      result.map((item) => item.title).toList(),
      ['Overdue', 'Today', 'Tomorrow'],
    );

    expect(result.first.priorityScore, 100);
    expect(result.first.suggestedMinutes, 60);
  });

  test('Tasks due today receive priority 90', () {
    final result = service.generateBaselinePlan(
      [
        task('Exam', dueAt: DateTime(2026, 12, 3)),
      ],
      now: referenceDate,
    );

    expect(result.single.priorityScore, 90);
    expect(result.single.suggestedMinutes, 60);
  });

  test('Tasks due tomorrow receive priority 80', () {
    final result = service.generateBaselinePlan(
      [
        task('Assignment', dueAt: DateTime(2026, 12, 4)),
      ],
      now: referenceDate,
    );

    expect(result.single.priorityScore, 80);
    expect(result.single.suggestedMinutes, 45);
  });

  test('Tasks due within seven days receive priority 60', () {
    final result = service.generateBaselinePlan(
      [
        task('Project', dueAt: DateTime(2026, 12, 9)),
      ],
      now: referenceDate,
    );

    expect(result.single.priorityScore, 60);
    expect(result.single.suggestedMinutes, 40);
  });

  test('Tasks due later receive priority 30', () {
    final result = service.generateBaselinePlan(
      [
        task('Future Exam', dueAt: DateTime(2026, 12, 20)),
      ],
      now: referenceDate,
    );

    expect(result.single.priorityScore, 30);
    expect(result.single.suggestedMinutes, 30);
  });

  test('Unscheduled tasks receive lowest priority', () {
    final result = service.generateBaselinePlan(
      [
        task('No Deadline'),
        task('Upcoming', dueAt: DateTime(2026, 12, 20)),
      ],
      now: referenceDate,
    );

    expect(result.last.title, 'No Deadline');
    expect(result.last.priorityScore, 10);
    expect(result.last.suggestedMinutes, 25);
  });

  test('Completed tasks are excluded', () {
    final result = service.generateBaselinePlan(
      [
        task(
          'Completed Exam',
          dueAt: DateTime(2026, 12, 3),
          completed: true,
        ),
        task('Pending Assignment'),
      ],
      now: referenceDate,
    );

    expect(result.length, 1);
    expect(result.single.title, 'Pending Assignment');
  });

  test('Tasks with empty titles are excluded', () {
    final result = service.generateBaselinePlan(
      [
        task(''),
        task('   '),
        task('Valid Task'),
      ],
      now: referenceDate,
    );

    expect(result.length, 1);
    expect(result.single.title, 'Valid Task');
  });

  test('Tasks with equal priority sort by earliest deadline', () {
    final result = service.generateBaselinePlan(
      [
        task('Later', dueAt: DateTime(2026, 12, 9)),
        task('Earlier', dueAt: DateTime(2026, 12, 5)),
      ],
      now: referenceDate,
    );

    expect(result.first.title, 'Earlier');
    expect(result.last.title, 'Later');
  });

  test('Empty task list produces no recommendations', () {
    final result = service.generateBaselinePlan(
      [],
      now: referenceDate,
    );

    expect(result, isEmpty);
  });

  test('Same input and reference date produce identical results', () {
    final tasks = [
      task('Exam', dueAt: DateTime(2026, 12, 4)),
      task('Notes'),
    ];

    final first = service.generateBaselinePlan(
      tasks,
      now: referenceDate,
    );

    final second = service.generateBaselinePlan(
      tasks,
      now: referenceDate,
    );

    expect(
      first.map((item) =>
        '${item.title}:${item.priorityScore}:${item.suggestedMinutes}'
      ).toList(),
      second.map((item) =>
        '${item.title}:${item.priorityScore}:${item.suggestedMinutes}'
      ).toList(),
    );
  });
}
