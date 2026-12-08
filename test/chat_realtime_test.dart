import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/models/chat_bot_model.dart';
import 'package:quran_app/screen/chat-bot/chat_bot_controller.dart';
import 'package:quran_app/services/chat_realtime_service.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _FakeSocket implements WebSocketChannel {
  final incoming = StreamController<dynamic>();
  final sent = <Map<String, dynamic>>[];
  bool closed = false;
  late final _sink = _FakeSink(this);

  @override
  Future<void> get ready => Future.value();
  @override
  Stream<dynamic> get stream => incoming.stream;
  @override
  WebSocketSink get sink => _sink;

  /// Kirim frame seperti server: `data` berupa string JSON.
  void server(String event, [Object? data, String? channel]) => incoming.add(
    jsonEncode({
      'event': event,
      if (data != null) 'data': jsonEncode(data),
      if (channel != null) 'channel': channel,
    }),
  );

  List<String> get events => [for (final f in sent) f['event'] as String];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSink implements WebSocketSink {
  final _FakeSocket socket;
  _FakeSink(this.socket);

  @override
  void add(dynamic data) =>
      socket.sent.add(jsonDecode(data as String) as Map<String, dynamic>);

  @override
  Future<void> close([int? closeCode, String? closeReason]) async =>
      socket.closed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Harness {
  final sockets = <_FakeSocket>[];
  final messages = <ChatMessage>[];
  final subscribed = <int>[];
  Uri? endpoint = Uri.parse('ws://reverb.test/app/key');
  String? auth = 'key:signature';

  late final service = ChatRealtimeService(
    fetchEndpoint: () async => endpoint,
    authorize: (socketId, channel) async => auth,
    onMessage: messages.add,
    onSubscribed: subscribed.add,
    connect: (_) {
      final socket = _FakeSocket();
      sockets.add(socket);
      return socket;
    },
  );

  Future<void> establish(WidgetTester tester) async {
    sockets.last.server('pusher:connection_established', {
      'socket_id': '1.2',
      'activity_timeout': 30,
    });
    await tester.pump();
  }
}

Map<String, dynamic> _message(int id, String role, String content) => {
  'message': {'id': id, 'chat_session_id': 7, 'role': role, 'content': content},
};

void main() {
  const event = r'App\Events\MessageSent';

  testWidgets('subscribes with the server signature and delivers messages', (
    tester,
  ) async {
    final h = _Harness();
    h.service.watch(7);
    await tester.pump();
    await h.establish(tester);

    expect(h.sockets.single.sent.single, {
      'event': 'pusher:subscribe',
      'data': {'channel': 'private-chat.7', 'auth': 'key:signature'},
    });

    final socket = h.sockets.single;
    socket.server(
      'pusher_internal:subscription_succeeded',
      {},
      'private-chat.7',
    );
    socket.server(event, _message(1, 'admin', 'Halo'), 'private-chat.7');
    socket.server(event, _message(2, 'admin', 'Bukan ini'), 'private-chat.8');
    socket.server('pusher:ping', {});
    await tester.pump();

    expect(h.subscribed, [7]);
    expect(h.messages.map((m) => m.content), ['Halo']);
    expect(h.messages.single.isAdmin, isTrue);
    expect(socket.events.last, 'pusher:pong');
    h.service.stop();
  });

  testWidgets('reconnects with a growing delay and resubscribes', (
    tester,
  ) async {
    final h = _Harness();
    h.service.watch(7);
    await tester.pump();

    await h.sockets[0].incoming.close();
    await tester.pump(const Duration(milliseconds: 999));
    expect(h.sockets, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(h.sockets, hasLength(2));

    await h.sockets[1].incoming.close();
    await tester.pump(const Duration(seconds: 1));
    expect(h.sockets, hasLength(2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(h.sockets, hasLength(3));

    await h.establish(tester);
    expect(h.sockets[2].events, ['pusher:subscribe']);
    h.service.stop();
  });

  testWidgets('pings a silent connection and replaces it without a pong', (
    tester,
  ) async {
    final h = _Harness();
    h.service.watch(7);
    await tester.pump();
    await h.establish(tester);

    await tester.pump(const Duration(seconds: 30));
    expect(h.sockets[0].events.last, 'pusher:ping');
    h.sockets[0].server('pusher:pong', {});
    await tester.pump(const Duration(seconds: 11));
    expect(h.sockets, hasLength(1));

    await tester.pump(const Duration(seconds: 30)); // ping, no answer
    await tester.pump(const Duration(seconds: 12));
    await tester.pump();
    expect(h.sockets, hasLength(2));
    expect(h.sockets[0].closed, isTrue);
    h.service.stop();
  });

  testWidgets('gives up when refused, disabled, or stopped', (tester) async {
    final refused = _Harness()..auth = null;
    refused.service.watch(7);
    await tester.pump();
    await refused.establish(tester);
    await tester.pump(const Duration(minutes: 2));
    expect(refused.sockets, hasLength(1));
    expect(refused.sockets.single.sent, isEmpty);

    final disabled = _Harness()..endpoint = null;
    disabled.service.watch(7);
    await tester.pump(const Duration(minutes: 2));
    expect(disabled.sockets, isEmpty);

    final stopped = _Harness();
    stopped.service.watch(7);
    await tester.pump();
    stopped.service.stop();
    stopped.service.reconnect();
    await tester.pump(const Duration(minutes: 2));
    expect(stopped.sockets, hasLength(1));
    expect(stopped.sockets.single.closed, isTrue);
  });

  testWidgets('switching conversation drops the old connection', (
    tester,
  ) async {
    final h = _Harness();
    h.service.watch(7);
    await tester.pump();
    h.service.watch(7); // same id: nothing new
    h.service.watch(8);
    await tester.pump();

    expect(h.sockets, hasLength(2));
    expect(h.sockets[0].closed, isTrue);
    h.sockets[0].server(event, _message(1, 'admin', 'Lama'), 'private-chat.7');
    await tester.pump();
    expect(h.messages, isEmpty);
    h.service.stop();
  });

  test('builds the websocket address from the server settings', () {
    Uri? build(String host, String scheme, int port, String api) =>
        ChatRealtimeService.endpointFrom({
          'enabled': true,
          'key': 'abc',
          'host': host,
          'port': port,
          'scheme': scheme,
        }, api);

    expect(
      build('quran.example.com', 'https', 443, 'https://api.test').toString(),
      startsWith('wss://quran.example.com:443/app/abc?protocol=7'),
    );
    // "localhost" on the server means the API host as seen from the device.
    expect(
      build('localhost', 'http', 8080, 'http://10.0.2.2:8000').toString(),
      startsWith('ws://10.0.2.2:8080/app/abc?'),
    );
    expect(
      ChatRealtimeService.endpointFrom({'enabled': false}, 'https://api.test'),
      isNull,
    );
  });

  testWidgets('the chat screen state merges realtime messages once', (
    tester,
  ) async {
    final controller = ChatBotController()..currentSessionId = 7;
    // The user's own message is shown before the server gives it an id.
    controller.messages.add(
      ChatMessage(content: 'Halo', role: 'user', isUser: true),
    );
    controller.showContactAdmin.value = true;

    void receive(int id, String role, String content, {int session = 7}) {
      final json = _message(id, role, content)['message']!;
      controller.onRealtimeMessage(
        ChatMessage.fromJson(
          {...json as Map, 'chat_session_id': session}.cast(),
        ),
      );
    }

    receive(1, 'user', 'Halo');
    receive(2, 'admin', 'Ada yang bisa dibantu?');
    receive(2, 'admin', 'Ada yang bisa dibantu?');
    receive(3, 'admin', 'Percakapan lain', session: 8);
    await tester.pump(const Duration(seconds: 1));

    expect(controller.messages.map((m) => m.id), [1, 2]);
    expect(controller.showContactAdmin.value, isFalse);
  });
}
