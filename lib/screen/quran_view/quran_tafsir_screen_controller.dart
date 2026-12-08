import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:quran_app/api/request.dart';
import 'package:quran_app/api/url.dart';
import 'package:quran_app/models/quran_page_model.dart';

class QuranTafsirScreenController extends GetxController {
  /// Halaman mushaf yang sedang dibaca (dikirim lewat Get.arguments).
  late final Datum page;

  /// ayah_id -> teks tafsir
  final tafsirs = <int, String>{}.obs;

  final isLoading = true.obs;
  final hasError = false.obs;
  final fontSize = 15.0.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    page = (args is Map && args['page'] is Datum)
        ? args['page'] as Datum
        : Datum(
            id: 0,
            pageNumber: 0,
            imagePath: '',
            juzNumbers: [],
            isTargetPage: false,
            ayahs: [],
          );
    fetchTafsir();
  }

  /// Ayat-ayat yang punya data (bukan halaman dummy) di halaman ini.
  List<AyahElement> get ayahs =>
      page.ayahs.where((e) => e.ayah != null).toList();

  Future<void> fetchTafsir() async {
    final ids = ayahs.map((e) => e.ayah!.id).toSet().toList();
    if (ids.isEmpty) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    hasError.value = false;
    try {
      final response = await Request().get(
        Url.quranTafsir,
        queryParameters: {'ayah_ids': ids.join(',')},
      );
      if (response.statusCode == 200) {
        final List<dynamic> data = response.data['data'] ?? [];
        final result = <int, String>{};
        for (final item in data) {
          final id = int.tryParse(item['ayah_id'].toString());
          final text = (item['text'] ?? '').toString().trim();
          if (id != null && text.isNotEmpty) result[id] = text;
        }
        tafsirs.assignAll(result);
      } else {
        hasError.value = true;
      }
    } catch (e) {
      debugPrint('Error fetching tafsir: $e');
      hasError.value = true;
    } finally {
      isLoading.value = false;
    }
  }

  void changeFontSize(double size) {
    fontSize.value = size.clamp(12.0, 24.0);
  }
}
