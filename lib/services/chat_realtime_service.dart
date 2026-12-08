import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:quran_app/api/url.dart';
import 'package:quran_app/models/chat_bot_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Pesan realtime satu percakapan chatbot lewat Laravel Reverb (protokol Pusher).
///
/// Alamat Reverb dan izin channel privat diminta ke server. Koneksi yang putus
/// disambung ulang sendiri; setiap kali berhasil berlangganan [onSubscribed]
/// dipanggil agar pesan yang terlewat bisa disusul.
class ChatRealtimeService {
  ChatRealtimeService({
    required this.fetchEndpoint,
    required this.authorize,
    required this.onMessage,
    required this.onSubscribed,
    WebSocketChannel Function(Uri uri)? connect,
  }) : _openSocket = connect ?? WebSocketChannel.connect;

  /// Alamat WebSocket Reverb, atau null bila realtime dimatikan di server.
  final Future<Uri?> Function() fetchEndpoint;

  /// Tanda tangan channel privat, atau null bila server menolak.
  final Future<String?> Function(String socketId, String channel) authorize;

  final void Function(ChatMessage message) onMessage;
  final void Function(int sessionId) onSubscribed;
  final WebSocketChannel Function(Uri uri) _openSocket;

  static const _connectTimeout = Duration(seconds: 10);
  static const _pongTimeout = Duration(seconds: 10);
  static const _maxRetrySeconds = 30;

  int? _sessionId;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retryTimer;
  Timer? _idleTimer;
  Duration _activityTimeout = const Duration(seconds: 30);

  /// Naik setiap koneksi ditutup, sehingga callback koneksi lama diabaikan.
  int _generation = 0;
  int _attempt = 0;

  /// Dengarkan satu percakapan. Aman dipanggil berulang untuk id yang sama.
  void watch(int sessionId) {
    if (_sessionId == sessionId) return;
    _sessionId = sessionId;
    _attempt = 0;
    _connect();
  }

  /// Sambung ulang sekarang, mis. saat app kembali dari background.
  void reconnect() {
    if (_sessionId == null) return;
    _attempt = 0;
    _connect();
  }

  void stop() {
    _sessionId = null;
    _close();
  }

  Future<void> _connect() async {
    _close();
    final sessionId = _sessionId;
    if (sessionId == null) return;
    final generation = _generation;

    try {
      final endpoint = await fetchEndpoint();
      if (generation != _generation || endpoint == null) return;

      final channel = _openSocket(endpoint);
      _channel = channel;
      await channel.ready.timeout(_connectTimeout);
      if (generation != _generation) return;

      _subscription = channel.stream.listen(
        (raw) => _handle(raw, generation, sessionId),
        onError: (Object e) => _retry(generation),
        onDone: () => _retry(generation),
      );
      _watchActivity(generation);
    } catch (e) {
      debugPrint('Chat realtime: gagal tersambung ($e)');
      _retry(generation);
    }
  }

  Future<void> _handle(dynamic raw, int generation, int sessionId) async {
    if (generation != _generation) return;
    _watchActivity(generation);

    try {
      final frame = jsonDecode(raw as String) as Map<String, dynamic>;
      final channel = 'private-chat.$sessionId';

      switch (frame['event']) {
        case 'pusher:connection_established':
          final data = _decodeData(frame['data']);
          final timeout = data['activity_timeout'];
          if (timeout is int && timeout > 0) {
            _activityTimeout = Duration(seconds: timeout);
            _watchActivity(generation);
          }
          final auth = await authorize(data['socket_id'] as String, channel);
          if (generation != _generation) return;
          if (auth == null) {
            // Ditolak server: mencoba terus tidak akan mengubah apa pun.
            _close();
            return;
          }
          _send('pusher:subscribe', {'channel': channel, 'auth': auth});

        case 'pusher:ping':
          _send('pusher:pong', {});

        case 'pusher_internal:subscription_succeeded':
          if (frame['channel'] != channel) return;
          _attempt = 0;
          onSubscribed(sessionId);

        case 'pusher:error':
          debugPrint('Chat realtime: ${frame['data']}');

        case r'App\Events\MessageSent':
          if (frame['channel'] != channel) return;
          final message = _decodeData(frame['data'])['message'];
          if (message is Map<String, dynamic>) {
            onMessage(ChatMessage.fromJson(message));
          }
      }
    } catch (e) {
      debugPrint('Chat realtime: gagal memproses pesan ($e)');
      // Gagal saat meminta izin: ulangi dari awal.
      _retry(generation);
    }
  }

  /// Field `data` protokol Pusher berupa string JSON.
  Map<String, dynamic> _decodeData(dynamic data) =>
      (data is String ? jsonDecode(data) : data) as Map<String, dynamic>;

  void _send(String event, Map<String, dynamic> data) {
    _channel?.sink.add(jsonEncode({'event': event, 'data': data}));
  }

  /// Koneksi yang diam di-ping; tanpa balasan dianggap putus.
  void _watchActivity(int generation) {
    _idleTimer?.cancel();
    _idleTimer = Timer(_activityTimeout, () {
      if (generation != _generation) return;
      _send('pusher:ping', {});
      _idleTimer = Timer(_pongTimeout, () => _retry(generation));
    });
  }

  void _retry(int generation) {
    if (generation != _generation || _sessionId == null) return;
    _close();
    // 1, 2, 4, 8, 16, lalu tiap 30 detik.
    final seconds = min(_maxRetrySeconds, 1 << min(_attempt, 5));
    _attempt++;
    _retryTimer = Timer(Duration(seconds: seconds), _connect);
  }

  void _close() {
    _generation++;
    _retryTimer?.cancel();
    _idleTimer?.cancel();
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close().catchError((Object _) {});
    _channel = null;
  }

  // ─── permintaan ke server ────────────────────────────────────────────────

  /// Dio terpisah dari [Request]: percobaan ulang di latar belakang tidak boleh
  /// memunculkan toast atau memaksa logout.
  static Future<Dio> _api() async {
    final token = (await SharedPreferences.getInstance()).getString(
      'access_token',
    );
    return Dio(
      BaseOptions(
        baseUrl: Url.baseUrl,
        connectTimeout: _connectTimeout,
        receiveTimeout: _connectTimeout,
        headers: {
          'Accept': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      ),
    );
  }

  static Future<Uri?> fetchEndpointFromServer() async {
    final response = await (await _api()).get(Url.chatBotRealtime);
    return endpointFrom(
      response.data['data'] as Map<String, dynamic>,
      Url.baseUrl,
    );
  }

  /// Susun URL WebSocket dari konfigurasi server.
  static Uri? endpointFrom(Map<String, dynamic> config, String apiBaseUrl) {
    if (config['enabled'] != true) return null;

    var host = config['host'] as String;
    // Di server lokal Reverb tercatat sebagai localhost, yang di emulator atau
    // perangkat menunjuk ke perangkat itu sendiri: pakai host API.
    if (const {'localhost', '127.0.0.1', '0.0.0.0', '::1'}.contains(host)) {
      host = Uri.parse(apiBaseUrl).host;
    }

    return Uri(
      scheme: config['scheme'] == 'https' ? 'wss' : 'ws',
      host: host,
      port: config['port'] as int,
      path: '/app/${config['key']}',
      queryParameters: {
        'protocol': '7',
        'client': 'quranuna',
        'version': '1.0',
      },
    );
  }

  static Future<String?> authorizeWithServer(
    String socketId,
    String channel,
    String? guestId,
  ) async {
    try {
      final response = await (await _api()).post(
        Url.chatBotRealtimeAuth,
        data: {
          'socket_id': socketId,
          'channel_name': channel,
          'guest_id': guestId,
        },
      );
      return response.data['auth'] as String?;
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) return null;
      rethrow;
    }
  }
}
