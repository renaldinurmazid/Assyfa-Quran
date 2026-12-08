import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:quran_app/controller/global/global_audio_controller.dart';
import 'package:quran_app/models/dzikir_model.dart';
import 'package:quran_app/widgets/app_toast.dart';

class DzikirShowScreenController extends GetxController {
  final title = ''.obs;
  final data = <DzikirModel>[].obs;
  final isLoading = true.obs;
  final isLandscape = false.obs;

  /// Set for Al-Matsurat only; the other dzikir have no recording.
  String? audioSlug;

  @override
  void onInit() {
    super.onInit();
    if (Get.arguments != null) {
      title.value = Get.arguments['title'] ?? '';
      final String slug = Get.arguments['slug'] ?? '';
      if (slug.startsWith('almasurat-')) audioSlug = slug;
      final dataPath = Get.arguments['data'] ?? '';
      if (dataPath.isNotEmpty) {
        loadDzikirData(dataPath);
      }
    }
  }

  void toggleOrientation() {
    isLandscape.value = !isLandscape.value;
    if (isLandscape.value) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }

  @override
  void onClose() {
    // Releasing the player lets the Quran screens use their own again.
    if (audioSlug != null &&
        GlobalAudioController.to.playingDzikirSlug.value == audioSlug) {
      GlobalAudioController.to.closePlayer();
    }
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.onClose();
  }

  Future<void> loadDzikirData(String path) async {
    try {
      isLoading.value = true;
      final String jsonString = await rootBundle.loadString(path);
      final List<dynamic> jsonData = json.decode(jsonString);
      data.value = jsonData.map((item) => DzikirModel.fromJson(item)).toList();
    } catch (e) {
      AppToast.error(message: 'Terjadi kesalahan saat memuat data dzikir');
    } finally {
      isLoading.value = false;
    }
  }
}
