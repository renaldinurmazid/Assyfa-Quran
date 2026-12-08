/// Pure planning of the adzan notifications and in-app playback, free of plugins
/// so it can be unit tested.
library;

/// API key => prayer name used in the UI and in the `notif_<name>` settings.
const Map<String, String> adzanPrayers = {
  'fajr': 'Subuh',
  'dhuhr': 'Dhuhur',
  'asr': 'Asar',
  'maghrib': 'Maghrib',
  'isha': 'Isya',
};

/// iOS keeps at most 64 pending notifications: 6 days x 5 prayers x 2, plus the
/// "open the app" notice, stays under that.
const int adzanScheduleDays = 6;

const Duration adzanReminderLead = Duration(minutes: 5);

/// Notification ids. Adzan ids are even and reminders odd; AppDelegate.swift
/// relies on that to mute the adzan banner while the app plays it itself.
const int adzanIdBase = 1000000;
const int adzanIdEnd = 1200000;
const int adzanRefreshNoticeId = 999999;

class DaySchedule {
  const DaySchedule(this.date, this.times);

  final DateTime date;
  final Map<String, dynamic> times;

  static DaySchedule? fromJson(dynamic json) {
    if (json is! Map) return null;
    final date = DateTime.tryParse('${json['date']}');
    final times = json['prayer_times'];
    if (date == null || times is! Map) return null;
    return DaySchedule(date, Map<String, dynamic>.from(times));
  }

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String().substring(0, 10),
    'prayer_times': times,
  };
}

class PrayerMoment {
  const PrayerMoment(this.name, this.time, this.id, this.setting);

  final String name;
  final DateTime time;

  /// Id of the adzan notification; the reminder uses `id + 1`.
  final int id;

  /// 'adzan' or 'beep' (silent prayers are left out).
  final String setting;

  String get soundName {
    if (setting == 'beep') return 'beep';
    return name == 'Subuh' ? 'adzan_subuh' : 'adzan_general';
  }

  /// Length of the bundled recording.
  Duration get soundLength {
    if (setting == 'beep') return const Duration(seconds: 7);
    return Duration(seconds: name == 'Subuh' ? 187 : 211);
  }
}

class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.soundName,
  });

  final int id;
  final String title;
  final String body;
  final DateTime time;
  final String soundName;
}

/// Upcoming days from [cached]; days it does not cover repeat [fallbackTimes]
/// (or the last known day), so an offline phone still gets its adzan.
List<DaySchedule> upcomingDays(
  List<DaySchedule> cached,
  Map<String, dynamic>? fallbackTimes,
  DateTime now,
) {
  final days = <DaySchedule>[];
  var latest = fallbackTimes;
  for (var offset = 0; offset < adzanScheduleDays; offset++) {
    final date = DateTime(now.year, now.month, now.day + offset);
    for (final day in cached) {
      if (day.date == date) latest = day.times;
    }
    if (latest != null) days.add(DaySchedule(date, latest));
  }
  return days;
}

/// Every non-silent prayer of [days], oldest first.
List<PrayerMoment> prayerMoments(
  List<DaySchedule> days,
  Map<String, String> settings,
) {
  final moments = <PrayerMoment>[];
  for (final day in days) {
    final date = day.date;
    final dayNumber =
        DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    var index = 0;
    for (final prayer in adzanPrayers.entries) {
      final id = adzanIdBase + (dayNumber % 10000) * 10 + index * 2;
      index++;
      final setting = settings[prayer.value] ?? 'adzan';
      final parts = '${day.times[prayer.key]}'.split(':');
      if (setting == 'silent' || parts.length < 2) continue;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1].split(' ').first);
      if (hour == null || minute == null) continue;
      moments.add(
        PrayerMoment(
          prayer.value,
          DateTime(date.year, date.month, date.day, hour, minute),
          id,
          setting,
        ),
      );
    }
  }
  return moments;
}

List<PlannedNotification> planNotifications(
  List<DaySchedule> days,
  Map<String, String> settings,
  DateTime now,
) {
  final planned = <PlannedNotification>[];
  for (final moment in prayerMoments(days, settings)) {
    if (moment.time.isAfter(now)) {
      planned.add(
        PlannedNotification(
          id: moment.id,
          title: 'Waktu ${moment.name} Telah Tiba',
          body: 'Mari tunaikan sholat ${moment.name}',
          time: moment.time,
          soundName: moment.soundName,
        ),
      );
    }
    final reminder = moment.time.subtract(adzanReminderLead);
    if (reminder.isAfter(now)) {
      planned.add(
        PlannedNotification(
          id: moment.id + 1,
          title:
              '${adzanReminderLead.inMinutes} Menit Lagi Waktu ${moment.name}',
          body: 'Yuk bersiap untuk sholat ${moment.name}',
          time: reminder,
          soundName: 'before_adzan',
        ),
      );
    }
  }

  // Nothing can be scheduled past the last day unless the app is opened again.
  if (planned.isNotEmpty) {
    final last = days.last.date;
    planned.add(
      PlannedNotification(
        id: adzanRefreshNoticeId,
        title: 'Perbarui jadwal adzan',
        body: 'Buka Quranuna agar adzan tetap berbunyi sesuai jadwal.',
        time: DateTime(last.year, last.month, last.day + 1, 3),
        soundName: 'silent',
      ),
    );
  }
  return planned;
}

/// The prayer whose recording should be sounding at [now], if any.
PrayerMoment? soundingPrayer(List<PrayerMoment> moments, DateTime now) {
  for (final moment in moments.reversed) {
    final elapsed = now.difference(moment.time);
    if (!elapsed.isNegative && elapsed < moment.soundLength) return moment;
  }
  return null;
}
