import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:quran_app/api/request.dart';
import 'package:quran_app/api/url.dart';
import 'package:quran_app/controller/global/global_audio_controller.dart';
import 'package:quran_app/services/adzan_schedule.dart';
import 'package:quran_app/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide owner of the adzan: keeps the coming days scheduled as
/// notifications and plays the full recording while the app is open. The player
/// belongs to no screen, so navigating around does not cut the adzan off.
class AdzanService extends GetxService with WidgetsBindingObserver {
  static AdzanService get to => Get.find();

  static const _scheduleKey = 'prayerSchedule';
  static const _handledKey = 'adzanHandledId';
  static const _latitudeKey = 'adzanLatitude';
  static const _longitudeKey = 'adzanLongitude';

  /// Name of the prayer being played in the app, null when quiet.
  final playingPrayer = RxnString();

  AudioPlayer? _player;
  Timer? _ticker;
  List<PrayerMoment> _moments = [];
  int? _playingId;
  DateTime? _lastFetch;
  Future<void> _queue = Future.value();
  bool _isForeground = true;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    reschedule().then((_) => sync());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _player?.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
    if (!_isForeground) return;

    final stale =
        _lastFetch == null ||
        DateTime.now().difference(_lastFetch!) > const Duration(hours: 1);
    stale ? sync() : reschedule();
    _tick();
  }

  /// Fetches the coming days for the location and schedules them. Without
  /// coordinates the last used ones apply.
  Future<void> sync({double? latitude, double? longitude}) async {
    final prefs = await SharedPreferences.getInstance();
    if (latitude != null && longitude != null) {
      await prefs.setDouble(_latitudeKey, latitude);
      await prefs.setDouble(_longitudeKey, longitude);
    }
    final lat = prefs.getDouble(_latitudeKey) ?? prefs.getDouble('latitude');
    final lng = prefs.getDouble(_longitudeKey) ?? prefs.getDouble('longitude');

    try {
      final response = await Request().get(
        Url.prayerTimes,
        queryParameters: {
          'days': '$adzanScheduleDays',
          if (lat != null && lng != null) 'latitude': '$lat',
          if (lat != null && lng != null) 'longitude': '$lng',
        },
        useToken: false,
      );
      final schedule = response.data['data']['schedule'];
      if (response.statusCode == 200 && schedule is List) {
        await prefs.setString(_scheduleKey, jsonEncode(schedule));
        _lastFetch = DateTime.now();
      }
    } catch (e) {
      debugPrint('AdzanService: keeping the cached schedule ($e)');
    }
    await reschedule();
  }

  /// Re-plans from what is stored, e.g. after a prayer's setting changed.
  Future<void> reschedule() {
    // One at a time: several screens ask for this when they open.
    return _queue = _queue.then((_) => _reschedule()).catchError((Object e) {
      debugPrint('AdzanService: scheduling failed ($e)');
    });
  }

  Future<void> _reschedule() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = <DaySchedule>[];
    final stored = prefs.getString(_scheduleKey);
    if (stored != null) {
      for (final item in jsonDecode(stored) as List) {
        final day = DaySchedule.fromJson(item);
        if (day != null) cached.add(day);
      }
    }
    final todayTimes = prefs.getString('prayerTimes');
    final now = DateTime.now();
    final days = upcomingDays(
      cached,
      todayTimes == null
          ? null
          : jsonDecode(todayTimes) as Map<String, dynamic>,
      now,
    );
    if (days.isEmpty) return;

    final settings = {
      for (final name in adzanPrayers.values)
        name: prefs.getString('notif_$name') ?? 'adzan',
    };
    _moments = prayerMoments(days, settings);

    if (_playingId != null && !_moments.any((m) => m.id == _playingId)) {
      await stop();
    }
    await NotificationService.replaceAdzanNotifications(
      planNotifications(days, settings, now),
    );
  }

  Future<void> _tick() async {
    if (!_isForeground || playingPrayer.value != null) return;

    final now = DateTime.now();
    final moment = soundingPrayer(_moments, now);
    if (moment == null || moment.id == _playingId) return;
    _playingId = moment.id;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getInt(_handledKey) == moment.id) return; // stopped or finished

    playingPrayer.value = moment.name;
    try {
      if (Get.isRegistered<GlobalAudioController>()) {
        await GlobalAudioController.to.audioPlayer.pause();
      }
      final player = _player ??= _createPlayer();
      await player.setAudioContext(
        AudioContext(
          // No audio focus: other sounds must not stop the adzan.
          android: const AudioContextAndroid(
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.none,
            stayAwake: true,
          ),
          iOS: AudioContextIOS(category: AVAudioSessionCategory.playback),
        ),
      );
      // Opened part-way through (say, by tapping the notification): join in.
      final elapsed = now.difference(moment.time);
      await player.play(
        AssetSource(
          moment.setting == 'beep'
              ? 'audio/beep.wav'
              : 'audio/${moment.soundName}.mp3',
        ),
        position: elapsed > const Duration(seconds: 3) ? elapsed : null,
      );
      // Android sounds the notification as well; drop it to avoid an echo.
      // (iOS is muted in AppDelegate.)
      if (Platform.isAndroid) {
        Future.delayed(const Duration(seconds: 2), () {
          NotificationService.cancel(moment.id);
        });
      }
    } catch (e) {
      debugPrint('AdzanService: playback failed ($e)');
      playingPrayer.value = null;
    }
  }

  AudioPlayer _createPlayer() {
    final player = AudioPlayer();
    player.onPlayerComplete.listen((_) => _finish());
    return player;
  }

  /// Only the user (or switching the prayer off) stops a running adzan.
  Future<void> stop() async {
    await _player?.stop();
    await _finish();
  }

  Future<void> _finish() async {
    playingPrayer.value = null;
    if (_playingId == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_handledKey, _playingId!);
  }
}
