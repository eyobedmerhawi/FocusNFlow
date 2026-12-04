
import 'package:cloud_firestore/cloud_firestore.dart';

class StudyRecommendation {
  final String title;
  final String reason;
  final int suggestedMinutes;
  final int priorityScore;
  final DateTime? dueAt;

  const StudyRecommendation({
    required this.title,
    required this.reason,
    required this.suggestedMinutes,
    required this.priorityScore,
    this.dueAt,
  });
}

class StudyPlanService {
  List<StudyRecommendation> generateBaselinePlan(
    List<Map<String, dynamic>> tasks, {
    DateTime? now,
  }) {
    final today = DateUtilsHelper.dateOnly(now ?? DateTime.now());

    final recommendations = <StudyRecommendation>[];

    for (final task in tasks) {
      if (task['completed'] == true) {
        continue;
      }

      final title = (task['title'] as String?)?.trim() ?? '';

      if (title.isEmpty) {
        continue;
      }

      final dueAt = _parseDate(task['dueAt']);

      int priorityScore;
      int suggestedMinutes;
      String reason;

      if (dueAt == null) {
        priorityScore = 10;
        suggestedMinutes = 25;
        reason = 'No deadline assigned. Schedule this when you have time.';
      } else {
        final dueDay = DateUtilsHelper.dateOnly(dueAt);
        final daysUntilDue = dueDay.difference(today).inDays;

        if (daysUntilDue < 0) {
          priorityScore = 100;
          suggestedMinutes = 60;
          reason = 'Overdue by ${-daysUntilDue} day(s). Prioritize this task.';
        } else if (daysUntilDue == 0) {
          priorityScore = 90;
          suggestedMinutes = 60;
          reason = 'Due today. Work on this first.';
        } else if (daysUntilDue == 1) {
          priorityScore = 80;
          suggestedMinutes = 45;
          reason = 'Due tomorrow. Make progress today.';
        } else if (daysUntilDue <= 7) {
          priorityScore = 60;
          suggestedMinutes = 40;
          reason = 'Due in $daysUntilDue days. Start preparing.';
        } else {
          priorityScore = 30;
          suggestedMinutes = 30;
          reason = 'Upcoming task. Make steady progress.';
        }
      }

      recommendations.add(
        StudyRecommendation(
          title: title,
          reason: reason,
          suggestedMinutes: suggestedMinutes,
          priorityScore: priorityScore,
          dueAt: dueAt,
        ),
      );
    }

    recommendations.sort((a, b) {
      final priorityComparison =
          b.priorityScore.compareTo(a.priorityScore);

      if (priorityComparison != 0) {
        return priorityComparison;
      }

      if (a.dueAt == null && b.dueAt != null) {
        return 1;
      }

      if (a.dueAt != null && b.dueAt == null) {
        return -1;
      }

      if (a.dueAt != null && b.dueAt != null) {
        final dateComparison = a.dueAt!.compareTo(b.dueAt!);

        if (dateComparison != 0) {
          return dateComparison;
        }
      }

      return a.title.compareTo(b.title);
    });

    return recommendations;
  }

  DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }
}

class DateUtilsHelper {
  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}
