import 'package:flutter/material.dart';

/// Recurring schedule type
enum RecurrenceType { none, daily, weekly, biweekly, monthly }

/// Priority level for schedules
enum SchedulePriority { low, medium, high, urgent }

class TreatmentSchedule {
  final String id;
  final String scanResultId;
  final String treatmentName;
  final String treatmentType;
  final String description;
  final String dosage;
  final DateTime scheduledDate;
  final DateTime? completedDate;
  final bool isCompleted;
  final bool isNotificationEnabled;
  final String notes;
  final int reminderDaysBefore;

  // Advanced features
  final RecurrenceType recurrence;
  final SchedulePriority priority;
  final bool isWeatherSensitive; // Skip if rain/bad weather
  final String? linkedFarmId;
  final int reminderMinutesBefore; // Additional reminder in minutes
  final List<String> tags;

  TreatmentSchedule({
    required this.id,
    required this.scanResultId,
    required this.treatmentName,
    required this.treatmentType,
    required this.description,
    required this.dosage,
    required this.scheduledDate,
    this.completedDate,
    this.isCompleted = false,
    this.isNotificationEnabled = true,
    this.notes = '',
    this.reminderDaysBefore = 0,
    this.recurrence = RecurrenceType.none,
    this.priority = SchedulePriority.medium,
    this.isWeatherSensitive = false,
    this.linkedFarmId,
    this.reminderMinutesBefore = 30,
    this.tags = const [],
  });

  factory TreatmentSchedule.fromJson(Map<String, dynamic> json) {
    bool parseBool(dynamic value, bool defaultValue) {
      if (value == null) return defaultValue;
      if (value is bool) return value;
      if (value is int) return value == 1;
      return defaultValue;
    }

    return TreatmentSchedule(
      id: json['id'] ?? '',
      scanResultId: json['scan_result_id'] ?? '',
      treatmentName: json['treatment_name'] ?? '',
      treatmentType: json['treatment_type'] ?? '',
      description: json['description'] ?? '',
      dosage: json['dosage'] ?? '',
      scheduledDate: DateTime.parse(json['scheduled_date']),
      completedDate: json['completed_date'] != null
          ? DateTime.parse(json['completed_date'])
          : null,
      isCompleted: parseBool(json['is_completed'], false),
      isNotificationEnabled: parseBool(json['notification_enabled'], true),
      notes: json['notes'] ?? '',
      reminderDaysBefore: json['reminder_days_before'] ?? 0,
      recurrence: RecurrenceType.values[json['recurrence'] ?? 0],
      priority: SchedulePriority.values[json['priority'] ?? 1],
      isWeatherSensitive: parseBool(json['weather_sensitive'], false),
      linkedFarmId: json['linked_farm_id'],
      reminderMinutesBefore: json['reminder_minutes_before'] ?? 30,
      tags: [
        for (final tag in (json['tags'] as String? ?? '').split(','))
          if (tag.isNotEmpty) tag,
      ],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'scan_result_id': scanResultId,
      'treatment_name': treatmentName,
      'treatment_type': treatmentType,
      'description': description,
      'dosage': dosage,
      'scheduled_date': scheduledDate.toIso8601String(),
      'completed_date': completedDate?.toIso8601String(),
      'is_completed': isCompleted ? 1 : 0,
      'notification_enabled': isNotificationEnabled ? 1 : 0,
      'notes': notes,
      'reminder_days_before': reminderDaysBefore,
      'recurrence': recurrence.index,
      'priority': priority.index,
      'weather_sensitive': isWeatherSensitive ? 1 : 0,
      'linked_farm_id': linkedFarmId,
      'reminder_minutes_before': reminderMinutesBefore,
      'tags': tags.join(','),
    };
  }

  /// Whole calendar days from today to the schedule. Negative when past.
  int get daysFromToday {
    final now = DateTime.now();
    return DateTime.utc(
      scheduledDate.year,
      scheduledDate.month,
      scheduledDate.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  }

  /// Get status text
  String get statusText {
    if (isCompleted) return 'Selesai';
    if (isOverdue) return 'Terlambat';
    if (daysFromToday == 0) return 'Hari Ini';
    if (daysFromToday == 1) return 'Besok';
    return '$daysFromToday hari lagi';
  }

  /// Icon for the treatment type
  IconData get typeIcon {
    switch (treatmentType.toLowerCase()) {
      case 'pesticide':
      case 'pestisida':
        return Icons.science_outlined;
      case 'fungicide':
      case 'fungisida':
        return Icons.coronavirus_outlined;
      case 'fertilizer':
      case 'pupuk':
        return Icons.compost;
      case 'organic':
      case 'organik':
        return Icons.eco_outlined;
      case 'watering':
      case 'penyiraman':
        return Icons.water_drop_outlined;
      case 'pruning':
      case 'pemangkasan':
        return Icons.content_cut;
      case 'harvesting':
      case 'panen':
        return Icons.agriculture_outlined;
      default:
        return Icons.assignment_outlined;
    }
  }

  /// Get color for treatment type
  Color get typeColor {
    switch (treatmentType.toLowerCase()) {
      case 'pesticide':
      case 'pestisida':
        return const Color(0xFFC23B2E);
      case 'fungicide':
      case 'fungisida':
        return const Color(0xFFB36B00);
      case 'fertilizer':
      case 'pupuk':
        return const Color(0xFF2F8050);
      case 'organic':
      case 'organik':
        return const Color(0xFF2F8050);
      case 'watering':
      case 'penyiraman':
        return const Color(0xFF4F7480);
      case 'pruning':
      case 'pemangkasan':
        return const Color(0xFF2F8050);
      case 'harvesting':
      case 'panen':
        return const Color(0xFFB36B00);
      default:
        return const Color(0xFF4F7480);
    }
  }

  /// Get priority color
  Color get priorityColor {
    switch (priority) {
      case SchedulePriority.low:
        return const Color(0xFF2F8050);
      case SchedulePriority.medium:
        return const Color(0xFF4F7480);
      case SchedulePriority.high:
        return const Color(0xFFB36B00);
      case SchedulePriority.urgent:
        return const Color(0xFFC23B2E);
    }
  }

  /// Get priority text
  String get priorityText {
    switch (priority) {
      case SchedulePriority.low:
        return 'Rendah';
      case SchedulePriority.medium:
        return 'Sedang';
      case SchedulePriority.high:
        return 'Tinggi';
      case SchedulePriority.urgent:
        return 'Mendesak';
    }
  }

  /// Get priority icon
  IconData get priorityIcon {
    switch (priority) {
      case SchedulePriority.low:
        return Icons.keyboard_arrow_down;
      case SchedulePriority.medium:
        return Icons.remove;
      case SchedulePriority.high:
        return Icons.keyboard_arrow_up;
      case SchedulePriority.urgent:
        return Icons.priority_high;
    }
  }

  /// Get recurrence text
  String get recurrenceText {
    switch (recurrence) {
      case RecurrenceType.none:
        return 'Sekali';
      case RecurrenceType.daily:
        return 'Harian';
      case RecurrenceType.weekly:
        return 'Mingguan';
      case RecurrenceType.biweekly:
        return '2 Minggu';
      case RecurrenceType.monthly:
        return 'Bulanan';
    }
  }

  /// Date of the next round of a recurring schedule, or null.
  DateTime? getNextOccurrence() {
    final date = scheduledDate;
    DateTime inDays(int days) => DateTime(
      date.year,
      date.month,
      date.day + days,
      date.hour,
      date.minute,
    );

    switch (recurrence) {
      case RecurrenceType.none:
        return null;
      case RecurrenceType.daily:
        return inDays(1);
      case RecurrenceType.weekly:
        return inDays(7);
      case RecurrenceType.biweekly:
        return inDays(14);
      case RecurrenceType.monthly:
        // 31 January is followed by 28 or 29 February, not by 3 March.
        final lastDay = DateTime(date.year, date.month + 2, 0).day;
        return DateTime(
          date.year,
          date.month + 1,
          date.day > lastDay ? lastDay : date.day,
          date.hour,
          date.minute,
        );
    }
  }

  /// The schedule to create when this one is completed, or null.
  TreatmentSchedule? nextRound(String id) {
    final next = getNextOccurrence();
    if (next == null) return null;
    return TreatmentSchedule(
      id: id,
      scanResultId: scanResultId,
      treatmentName: treatmentName,
      treatmentType: treatmentType,
      description: description,
      dosage: dosage,
      scheduledDate: next,
      isNotificationEnabled: isNotificationEnabled,
      notes: notes,
      reminderDaysBefore: reminderDaysBefore,
      recurrence: recurrence,
      priority: priority,
      isWeatherSensitive: isWeatherSensitive,
      linkedFarmId: linkedFarmId,
      reminderMinutesBefore: reminderMinutesBefore,
      tags: tags,
    );
  }

  /// Check if schedule is overdue
  bool get isOverdue => !isCompleted && scheduledDate.isBefore(DateTime.now());

  /// Check if schedule is today
  bool get isToday {
    final now = DateTime.now();
    return scheduledDate.year == now.year &&
        scheduledDate.month == now.month &&
        scheduledDate.day == now.day;
  }

  /// Check if schedule is upcoming (within 3 days)
  bool get isUpcoming {
    final diff = scheduledDate.difference(DateTime.now());
    return !isCompleted && diff.inDays >= 0 && diff.inDays <= 3;
  }

  /// Get time until schedule
  String get timeUntil {
    if (isCompleted) return 'Selesai';

    final diff = scheduledDate.difference(DateTime.now());
    if (diff.isNegative) {
      if (diff.inDays.abs() > 0) {
        return '${diff.inDays.abs()} hari yang lalu';
      } else if (diff.inHours.abs() > 0) {
        return '${diff.inHours.abs()} jam yang lalu';
      } else {
        return '${diff.inMinutes.abs()} menit yang lalu';
      }
    } else {
      if (diff.inDays > 0) {
        return 'Dalam ${diff.inDays} hari';
      } else if (diff.inHours > 0) {
        return 'Dalam ${diff.inHours} jam';
      } else if (diff.inMinutes > 0) {
        return 'Dalam ${diff.inMinutes} menit';
      } else {
        return 'Sekarang!';
      }
    }
  }

  TreatmentSchedule copyWith({
    String? id,
    String? scanResultId,
    String? treatmentName,
    String? treatmentType,
    String? description,
    String? dosage,
    DateTime? scheduledDate,
    DateTime? completedDate,
    bool? isCompleted,
    bool? isNotificationEnabled,
    String? notes,
    int? reminderDaysBefore,
    RecurrenceType? recurrence,
    SchedulePriority? priority,
    bool? isWeatherSensitive,
    String? linkedFarmId,
    int? reminderMinutesBefore,
    List<String>? tags,
  }) {
    return TreatmentSchedule(
      id: id ?? this.id,
      scanResultId: scanResultId ?? this.scanResultId,
      treatmentName: treatmentName ?? this.treatmentName,
      treatmentType: treatmentType ?? this.treatmentType,
      description: description ?? this.description,
      dosage: dosage ?? this.dosage,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      completedDate: completedDate ?? this.completedDate,
      isCompleted: isCompleted ?? this.isCompleted,
      isNotificationEnabled:
          isNotificationEnabled ?? this.isNotificationEnabled,
      notes: notes ?? this.notes,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      recurrence: recurrence ?? this.recurrence,
      priority: priority ?? this.priority,
      isWeatherSensitive: isWeatherSensitive ?? this.isWeatherSensitive,
      linkedFarmId: linkedFarmId ?? this.linkedFarmId,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      tags: tags ?? this.tags,
    );
  }
}
