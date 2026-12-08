import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:quran_app/services/adzan_schedule.dart';
import 'package:quran_app/services/deep_link_service.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// Prevents multiple initializations
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      print('NotificationService: Could not set local location: $e');
      // Fallback to Asia/Jakarta since the app is for Indonesian users
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (_) {}
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        final String? payload = response.payload;
        if (payload != null) {
          await DeepLinkService.handlePayload(payload);
        }
      },
    );

    // Handle the case where the app was launched from a notification (terminated state)
    final NotificationAppLaunchDetails? notificationAppLaunchDetails =
        await _notificationsPlugin.getNotificationAppLaunchDetails();
    if (notificationAppLaunchDetails?.didNotificationLaunchApp ?? false) {
      final String? payload =
          notificationAppLaunchDetails?.notificationResponse?.payload;
      if (payload != null) {
        Future.delayed(const Duration(seconds: 1), () {
          DeepLinkService.handlePayload(payload);
        });
      }
    }

    // Request notification permission for Android 13+ (API 33+)
    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      // Request POST_NOTIFICATIONS permission (Android 13+)
      await androidPlugin.requestNotificationsPermission();
      // Request exact alarm permission for Android 12+ (API 31+)
      await androidPlugin.requestExactAlarmsPermission();
    }

    _initialized = true;
    print('NotificationService: Initialized successfully');
  }

  /// Check if exact alarms permission is granted (Android 12+ / API 31+)
  static Future<bool> canScheduleExactAlarms() async {
    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return true; // non-Android, assume ok
    return await androidPlugin.canScheduleExactNotifications() ?? false;
  }

  /// Minta user untuk mengizinkan exact alarm di Settings (Android 12+)
  static Future<void> requestExactAlarmPermission() async {
    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.requestExactAlarmsPermission();
    }
  }

  /// Swaps the pending adzan notifications for [planned]. Only pending ones are
  /// cancelled: cancelling a delivered notification would cut off its sound.
  static Future<void> replaceAdzanNotifications(
    List<PlannedNotification> planned,
  ) async {
    final keep = {for (final item in planned) item.id};
    for (final pending
        in await _notificationsPlugin.pendingNotificationRequests()) {
      final id = pending.id;
      // 1-5 and 11-15 were the daily repeating ids of earlier versions.
      final isOurs =
          id == adzanRefreshNoticeId ||
          (id >= adzanIdBase && id < adzanIdEnd) ||
          (id >= 1 && id <= 5) ||
          (id >= 11 && id <= 15);
      if (isOurs && !keep.contains(id)) await _notificationsPlugin.cancel(id);
    }

    for (final item in planned) {
      try {
        await _schedulePrayerNotification(item);
      } catch (e) {
        print('NotificationService: Failed to schedule ${item.title}: $e');
      }
    }
    print('NotificationService: ${planned.length} adzan notifications planned');
  }

  /// Nama file suara di bundle iOS (ios/Runner). iOS membatasi suara notifikasi
  /// maksimal 30 detik, sehingga adzan di sini adalah versi potongan (.caf).
  static String? _iosSoundFile(String soundName) {
    switch (soundName) {
      case 'beep':
        return 'beep.wav';
      case 'before_adzan':
        return 'before_adzan.wav';
      case 'adzan_subuh':
        return 'adzan_subuh.caf';
      case 'adzan_general':
        return 'adzan_general.caf';
      default:
        return null;
    }
  }

  static Future<void> _schedulePrayerNotification(
    PlannedNotification item,
  ) async {
    final soundName = item.soundName;
    final String? androidSoundRawResourceName = soundName == 'silent'
        ? null
        : soundName;

    // v3: channel Android tidak bisa diubah suaranya setelah dibuat, jadi ID dinaikkan
    // agar channel lama (yang mungkin tersimpan tanpa suara) dibuat ulang.
    String channelId = 'prayer_channel_v3_$soundName';
    String channelName = 'Prayer Times ($soundName)';

    // Register notification channel explicitly on Android with audio attributes
    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelId,
          channelName,
          description: 'Notifikasi jadwal waktu sholat dan adzan',
          importance: Importance.max,
          playSound: androidSoundRawResourceName != null,
          sound: androidSoundRawResourceName != null
              ? RawResourceAndroidNotificationSound(androidSoundRawResourceName)
              : null,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          enableVibration: true,
        ),
      );
    }

    AndroidNotificationDetails androidUniqueDetails =
        AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: 'Notifications for prayer times',
          importance: Importance.max,
          priority: Priority.high,
          playSound: androidSoundRawResourceName != null,
          sound: androidSoundRawResourceName != null
              ? RawResourceAndroidNotificationSound(androidSoundRawResourceName)
              : null,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          // Ensure notification appears even in Do Not Disturb on some devices
          category: AndroidNotificationCategory.alarm,
          fullScreenIntent: soundName.startsWith('adzan_'),
        );

    NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidUniqueDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: _iosSoundFile(soundName),
      ),
    );

    final tzScheduledTime = tz.TZDateTime.from(item.time, tz.local);
    if (!tzScheduledTime.isAfter(tz.TZDateTime.now(tz.local))) return;

    // Menggunakan AndroidScheduleMode.alarmClock jika izin exact alarm aktif.
    // Mode alarmClock adalah prioritas tertinggi di Android (setara jam weker sistem),
    // menjamin perangkat terbangun dari mode tidur / Doze mode.
    final bool exactAlarmsGranted = await canScheduleExactAlarms();
    final AndroidScheduleMode scheduleMode = exactAlarmsGranted
        ? AndroidScheduleMode.alarmClock
        : AndroidScheduleMode.inexact;

    if (!exactAlarmsGranted) {
      print(
        'NotificationService: exactAlarm permission not granted, using inexact mode for id=${item.id}',
      );
    }

    await _notificationsPlugin.zonedSchedule(
      item.id,
      item.title,
      item.body,
      tzScheduledTime,
      platformChannelSpecifics,
      androidScheduleMode: scheduleMode,
    );
  }

  static Future<void> showProgressNotification(
    int progress,
    int total,
    String title,
  ) async {
    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'quran_download_channel',
          'Quran Download',
          channelDescription: 'Notification for Quran download progress',
          importance: Importance.low,
          priority: Priority.low,
          showProgress: true,
          maxProgress: total,
          progress: progress,
          onlyAlertOnce: true,
          ongoing: true,
          silent: true,
        );

    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _notificationsPlugin.show(
      100,
      title,
      '$progress / $total Halaman',
      platformChannelSpecifics,
    );
  }

  static Future<void> showGeneralNotification({
    required int id,
    required String title,
    required String body,
    String? url,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'general_notification_channel',
          'General Notifications',
          channelDescription: 'Generic notifications for the app',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: DarwinNotificationDetails(),
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      platformChannelSpecifics,
      payload: url,
    );
  }

  static Future<void> showCompleteNotification(
    String title,
    String body,
  ) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'quran_download_channel',
          'Quran Download',
          channelDescription: 'Notification for Quran download status',
          importance: Importance.high,
          priority: Priority.high,
        );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );

    await _notificationsPlugin.show(100, title, body, platformChannelSpecifics);
  }

  static Future<void> showBigPictureNotification({
    required int id,
    required String title,
    required String body,
    required String assetPath,
    String? url,
  }) async {
    final ByteData byteData = await rootBundle.load(assetPath);
    final Uint8List uint8list = byteData.buffer.asUint8List();

    final BigPictureStyleInformation bigPictureStyleInformation =
        BigPictureStyleInformation(
          ByteArrayAndroidBitmap(uint8list),
          largeIcon: ByteArrayAndroidBitmap(uint8list),
          contentTitle: title,
          summaryText: body,
        );

    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'big_picture_notification_channel',
          'Big Picture Notifications',
          channelDescription: 'Notifications with images',
          importance: Importance.max,
          priority: Priority.high,
          styleInformation: bigPictureStyleInformation,
        );

    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: const DarwinNotificationDetails(),
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      platformChannelSpecifics,
      payload: url,
    );
  }

  static Future<void> cancel(int id) async {
    await _notificationsPlugin.cancel(id);
  }
}
