import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/services/adzan_schedule.dart';

Map<String, dynamic> times(String fajr) => {
  'fajr': fajr,
  'dhuhr': '11:50',
  'asr': '15:15',
  'maghrib': '18:05',
  'isha': '19:20',
};

void main() {
  final now = DateTime(2026, 12, 29, 3);
  final cached = [
    for (var i = 0; i < adzanScheduleDays; i++)
      DaySchedule(DateTime(2026, 12, 29 + i), times('04:1$i')),
  ];

  test('every day gets its own times, across a year boundary', () {
    final planned = planNotifications(upcomingDays(cached, null, now), {}, now);

    expect(planned.length, adzanScheduleDays * 10 + 1);
    expect(planned.length, lessThanOrEqualTo(64));
    expect({for (final p in planned) p.id}.length, planned.length);

    final subuh = planned.where((p) => p.title == 'Waktu Subuh Telah Tiba');
    expect(subuh.map((p) => p.time), [
      for (var i = 0; i < adzanScheduleDays; i++)
        DateTime(2026, 12, 29 + i, 4, 10 + i),
    ]);
    expect(planned.last.id, adzanRefreshNoticeId);
    expect(planned.last.time, DateTime(2027, 1, 4, 3));
  });

  test(
    'reminders come 5 minutes early; past and silent prayers are skipped',
    () {
      final afterReminder = DateTime(2026, 12, 29, 4, 7);
      final planned = planNotifications(
        upcomingDays(cached, null, afterReminder),
        {'Isya': 'silent', 'Asar': 'beep'},
        afterReminder,
      );
      final today = planned.where((p) => p.time.day == 29).toList();

      expect(today.first.title, 'Waktu Subuh Telah Tiba');
      expect(today.any((p) => p.title.contains('Isya')), isFalse);
      final dhuhur = today.where((p) => p.title.contains('Dhuhur')).toList();
      expect(dhuhur.map((p) => p.time), [
        DateTime(2026, 12, 29, 11, 50),
        DateTime(2026, 12, 29, 11, 45),
      ]);
      expect(
        today.firstWhere((p) => p.title == 'Waktu Asar Telah Tiba').soundName,
        'beep',
      );
      // Adzan ids are even, reminders odd (AppDelegate.swift depends on it).
      expect(
        today.every((p) => p.id.isEven == p.title.startsWith('Waktu')),
        isTrue,
      );
    },
  );

  test('without a fresh schedule the last known times are repeated', () {
    expect(upcomingDays([], null, now), isEmpty);
    expect(upcomingDays([], times('04:00'), now).length, adzanScheduleDays);

    final later = DateTime(2027, 1, 2, 3);
    final days = upcomingDays(cached, times('09:99'), later);
    expect(days.last.times['fajr'], '04:15');
  });

  test('the recording plays only while its adzan is due', () {
    final moments = prayerMoments(upcomingDays(cached, null, now), {});
    String? at(int hour, int minute) =>
        soundingPrayer(moments, DateTime(2026, 12, 29, hour, minute))?.name;

    expect(at(11, 49), isNull);
    expect(at(11, 50), 'Dhuhur');
    expect(at(11, 53), 'Dhuhur');
    expect(at(11, 54), isNull);
  });
}
