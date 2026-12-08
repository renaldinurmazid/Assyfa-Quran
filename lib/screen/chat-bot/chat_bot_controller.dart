import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quran_app/api/request.dart';
import 'package:quran_app/api/url.dart';
import 'package:quran_app/models/chat_bot_model.dart';
import 'package:quran_app/services/chat_realtime_service.dart';
import 'package:quran_app/widgets/app_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatBotController extends GetxController with WidgetsBindingObserver {
  final textController = TextEditingController();
  final messages = <ChatMessage>[].obs;
  final sessions = <ChatSession>[].obs;

  final isWaitingReply = false.obs;
  final isLoadingSessions = false.obs;
  final isLoadingHistory = false.obs;
  final showContactAdmin = false.obs;

  int? currentSessionId;
  String? _guestId;
  final ScrollController scrollController = ScrollController();

  late final ChatRealtimeService _realtime = ChatRealtimeService(
    fetchEndpoint: ChatRealtimeService.fetchEndpointFromServer,
    authorize: (socketId, channel) =>
        ChatRealtimeService.authorizeWithServer(socketId, channel, _guestId),
    onMessage: onRealtimeMessage,
    onSubscribed: _syncMessages,
  );

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _initGuestId().then((_) {
      getSessions();
    });

    // Add default greeting
    messages.add(
      ChatMessage(
        content:
            "Assalamu'alaikum! Saya Una, asisten virtual Quranuna. Ada yang bisa Una bantu hari ini?",
        role: 'model',
        isUser: false,
      ),
    );
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _realtime.stop();
    textController.dispose();
    scrollController.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Socket sering mati diam-diam selama app di background.
    if (state == AppLifecycleState.resumed) _realtime.reconnect();
  }

  Future<void> _initGuestId() async {
    final prefs = await SharedPreferences.getInstance();
    _guestId = prefs.getString('guest_id');
    if (_guestId == null) {
      // Generate a random guest ID
      final rand = Random();
      _guestId =
          'guest_${DateTime.now().millisecondsSinceEpoch}_${rand.nextInt(10000)}';
      await prefs.setString('guest_id', _guestId!);
    }
  }

  Future<void> getSessions() async {
    if (_guestId == null) return;
    isLoadingSessions.value = true;
    try {
      final response = await Request().get(
        '${Url.chatBotSessions}?guest_id=$_guestId',
      );
      if (response.statusCode == 200 && response.data['data'] != null) {
        final List data = response.data['data'];
        sessions.value = data.map((e) => ChatSession.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('Error getting sessions: $e');
    } finally {
      isLoadingSessions.value = false;
    }
  }

  Future<void> loadSession(int sessionId) async {
    if (_guestId == null) return;
    isLoadingHistory.value = true;
    currentSessionId = sessionId;
    _realtime.stop();

    try {
      final response = await Request().get(
        '${Url.chatBotSessions}/$sessionId?guest_id=$_guestId',
      );
      if (response.statusCode == 200 && response.data['data'] != null) {
        final sessionData = ChatSession.fromJson(response.data['data']);
        messages.value = sessionData.messages;
        _checkIfAdminNeeded();
        _scrollToBottom();
        // Pengguna bisa sudah pindah percakapan selagi riwayat dimuat.
        if (currentSessionId == sessionId) _realtime.watch(sessionId);
      }
    } catch (e) {
      AppToast.error(message: 'Gagal memuat riwayat obrolan', title: 'Error');
      debugPrint('Error getting messages: $e');
    } finally {
      isLoadingHistory.value = false;
    }
  }

  void _checkIfAdminNeeded() {
    // Hanya eskalasi yang belum dibalas admin.
    final lastReply = messages.lastIndexWhere((m) => m.isAdmin);
    showContactAdmin.value = messages
        .skip(lastReply + 1)
        .any(
          (m) =>
              m.isEscalated ||
              m.content.toLowerCase().contains('dialihkan ke admin') ||
              m.content.toLowerCase().contains('admin quranuna'),
        );
  }

  Future<void> deleteSession(int sessionId) async {
    if (_guestId == null) return;
    try {
      final response = await Request().delete(
        '${Url.chatBotSessions}/$sessionId?guest_id=$_guestId',
      );
      if (response.statusCode == 200) {
        sessions.removeWhere((element) => element.id == sessionId);
        if (currentSessionId == sessionId) {
          startNewChat();
        }
        AppToast.success(message: 'Riwayat obrolan berhasil dihapus');
      }
    } catch (e) {
      AppToast.error(
        message: 'Gagal menghapus riwayat obrolan',
        title: 'Error',
      );
      debugPrint('Error deleting session: $e');
    }
  }

  void startNewChat() {
    _realtime.stop();
    currentSessionId = null;
    showContactAdmin.value = false;
    messages.clear();
    messages.add(
      ChatMessage(
        content:
            "Assalamu'alaikum! Saya Una, asisten virtual Quranuna. Ada yang bisa Una bantu hari ini?",
        role: 'model',
        isUser: false,
      ),
    );
  }

  Future<void> sendMessage() async {
    final text = textController.text.trim();
    if (text.isEmpty) return;

    // Reset contact admin banner setiap kali user kirim pesan baru
    showContactAdmin.value = false;

    // Add user message to UI immediately
    messages.add(ChatMessage(content: text, role: 'user', isUser: true));
    textController.clear();
    _scrollToBottom();

    isWaitingReply.value = true;

    try {
      final response = await Request().post(
        Url.chatBotSend,
        data: {
          'message': text,
          'chat_session_id': currentSessionId,
          'guest_id': _guestId,
        },
      );

      if (response.statusCode == 200) {
        final responseData = response.data;
        if (responseData['session'] != null) {
          final updatedSession = ChatSession.fromJson(responseData['session']);
          // If this is a new session, update currentSessionId and reload sessions
          if (currentSessionId == null) {
            currentSessionId = updatedSession.id;
            getSessions(); // Refresh history
          }
          if (currentSessionId == updatedSession.id) {
            _realtime.watch(updatedSession.id);
          }
        }

        if (responseData['user_message'] != null) {
          final uMsg = ChatMessage.fromJson(responseData['user_message']);
          final optimisticIndex = messages.indexWhere(
            (m) =>
                m.id == null &&
                m.content == uMsg.content &&
                m.role == uMsg.role,
          );
          if (optimisticIndex != -1) {
            messages[optimisticIndex] = uMsg;
          }
        }

        // Cek flag is_escalated dari API (dukung boolean, int 1, string '1')
        final rawEscalated = responseData['is_escalated'];
        final isEscalated =
            rawEscalated == true ||
            rawEscalated == 1 ||
            rawEscalated == '1' ||
            rawEscalated == 'true';

        String replyContent = '';
        if (responseData['reply_message'] != null) {
          final reply = ChatMessage.fromJson(responseData['reply_message']);
          replyContent = reply.content;
          if (!messages.any((m) => m.id == reply.id)) {
            messages.add(reply);
            _scrollToBottom();
          }
        }

        final isEscalationText =
            replyContent.toLowerCase().contains('dialihkan ke admin') ||
            replyContent.toLowerCase().contains('admin quranuna');

        // Tampilkan banner kontak admin jika: AI eskalasi atau teks pengalihan atau tidak ada balasan
        if (isEscalated ||
            isEscalationText ||
            responseData['reply_message'] == null) {
          showContactAdmin.value = true;
        }
      } else {
        // Status code bukan 200 — AI gagal menjawab
        showContactAdmin.value = true;
        AppToast.error(message: 'Gagal mengirim pesan', title: 'Error');
      }
    } catch (e) {
      debugPrint('sendMessage error: $e');
      showContactAdmin.value = true;
      AppToast.error(message: 'Gagal mengirim pesan', title: 'Error');
    } finally {
      isWaitingReply.value = false;
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /* =======================
   * REALTIME
   * ======================= */
  @visibleForTesting
  void onRealtimeMessage(ChatMessage message) {
    if (message.chatSessionId != currentSessionId) return;
    if (_merge(message)) _scrollToBottom();
  }

  /// Susul pesan yang terkirim selagi belum tersambung.
  Future<void> _syncMessages(int sessionId) async {
    try {
      final response = await Request().get(
        '${Url.chatBotSessions}/$sessionId?guest_id=$_guestId',
      );
      final data = response.data['data'];
      if (currentSessionId != sessionId || data == null) return;

      var added = false;
      for (final message in ChatSession.fromJson(data).messages) {
        if (_merge(message)) added = true;
      }
      if (added) _scrollToBottom();
    } catch (e) {
      debugPrint('Error syncing messages: $e');
    }
  }

  /// Masukkan pesan dari server tanpa menggandakannya. True bila bertambah.
  bool _merge(ChatMessage message) {
    if (messages.any((m) => m.id == message.id)) return false;

    // Pesan pengguna sudah tampil sebelum server memberinya id.
    final pending = messages.indexWhere(
      (m) =>
          m.id == null &&
          m.isUser &&
          message.isUser &&
          m.content == message.content,
    );
    if (pending != -1) {
      messages[pending] = message;
      return false;
    }

    messages.add(message);
    // Admin sudah membalas di sini: ajakan menghubungi admin tidak perlu lagi.
    if (message.isAdmin) showContactAdmin.value = false;
    return true;
  }
}
