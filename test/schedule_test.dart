import 'package:agrivision_ntb/models/treatment_schedule.dart';
import 'package:agrivision_ntb/providers/app_provider.dart';
import 'package:agrivision_ntb/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'helpers.dart';

TreatmentSchedule schedule(DateTime date, RecurrenceType recurrence) =>
    TreatmentSchedule(
      id: 's1',
      scanResultId: '',
      treatmentName: 'Pupuk',
      treatmentType: 'pupuk',
      description: '',
      dosage: '',
      scheduledDate: date,
      recurrence: recurrence,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useTestDatabase();
  setUp(() {
    ignoreNotifications();
    SharedPreferences.setMockInitialValues({});
  });

  test('scheduling initializes the local timezone', () async {
    await NotificationService().scheduleTreatmentReminder(
      schedule(
        DateTime.now().add(const Duration(hours: 2)),
        RecurrenceType.none,
      ),
    );
    expect(tz.local.name, 'Asia/Makassar');
  });

  test('monthly schedules stay inside the month', () {
    DateTime? next(DateTime date) =>
        schedule(date, RecurrenceType.monthly).getNextOccurrence();
    expect(next(DateTime(2027, 1, 31, 7)), DateTime(2027, 2, 28, 7));
    expect(next(DateTime(2027, 12, 15)), DateTime(2028, 1, 15));
  });

  test('status counts calendar days, not periods of 24 hours', () {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 0, 1);
    expect(schedule(tomorrow, RecurrenceType.none).statusText, 'Besok');
  });

  test('completing a weekly schedule plans the next one', () async {
    final provider = AppProvider();
    addTearDown(provider.dispose);
    final date = DateTime.now().add(const Duration(hours: 5));
    await provider.addTreatmentSchedule(schedule(date, RecurrenceType.weekly));
    await provider.completeSchedule('s1');
    expect(provider.schedules, hasLength(2));
    final next = provider.upcomingSchedules.single;
    expect(
      next.daysFromToday - schedule(date, RecurrenceType.none).daysFromToday,
      7,
    );
    expect(next.id, isNot('s1'));
  });

  test('an overdue schedule stays visible after a restart', () async {
    final first = AppProvider();
    await first.addTreatmentSchedule(
      schedule(
        DateTime.now().subtract(const Duration(days: 2)),
        RecurrenceType.none,
      ),
    );
    first.dispose();
    final second = AppProvider();
    addTearDown(second.dispose);
    await second.initialize();
    expect(second.upcomingSchedules.single.isOverdue, isTrue);
  });

  test('notification ids are stable and fit in 31 bits', () {
    // FNV-1a of "abc|", so the value can never change between app starts.
    expect(NotificationService.notificationId('abc'), 1446282837);
    final ids = {
      for (final kind in ['', 'minutes', 'days', 'overdue'])
        NotificationService.notificationId('1766650000000', kind),
    };
    expect(ids, hasLength(4));
    expect(ids.every((id) => id >= 0 && id <= 0x7fffffff), isTrue);
  });
}
