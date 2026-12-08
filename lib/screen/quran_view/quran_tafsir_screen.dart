import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/screen/quran_view/quran_tafsir_screen_controller.dart';
import 'package:quran_app/theme/app_color.dart';
import 'package:quran_app/theme/font.dart';

/// Menampilkan tafsir (Kemenag) dari semua ayat yang ada di satu halaman mushaf.
///
/// Arguments: `{'page': Datum, 'slug': String}`.
class QuranTafsirScreen extends StatelessWidget {
  const QuranTafsirScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(QuranTafsirScreenController());
    final isDark = context.isDarkMode;
    final primary = isDark ? AppColor.primaryColorDark : AppColor.primaryColor;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(LucideIcons.arrowLeft),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tafsir', style: pBold18),
            Text(
              'Halaman ${controller.page.pageNumber} · Tafsir Kemenag',
              style: pRegular12.copyWith(color: AppColor.globalTextSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ukuran font',
            onPressed: () => _showFontSizeSheet(context, controller),
            icon: const Icon(LucideIcons.aArrowUp),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: CircularProgressIndicator(color: primary, strokeWidth: 2.5),
          );
        }

        final ayahs = controller.ayahs;
        if (ayahs.isEmpty) {
          return _buildMessage(
            context,
            icon: LucideIcons.bookOpen,
            text: 'Tidak ada ayat pada halaman ini.',
          );
        }

        if (controller.hasError.value) {
          return _buildMessage(
            context,
            icon: LucideIcons.wifiOff,
            text: 'Gagal memuat tafsir. Periksa koneksi internet Anda.',
            onRetry: controller.fetchTafsir,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          itemCount: ayahs.length,
          itemBuilder: (context, index) {
            final ayah = ayahs[index].ayah!;
            final previous = index > 0 ? ayahs[index - 1].ayah : null;
            // Tampilkan judul surah di awal halaman dan saat pindah surah.
            final showSurahHeader =
                previous == null || previous.surahId != ayah.surahId;
            final text = controller.tafsirs[ayah.id];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showSurahHeader) ...[
                  SizedBox(height: index == 0 ? 8 : 20),
                  Text(
                    ayah.surah?.name ?? 'Surah ${ayah.surahId}',
                    style: pBold16.copyWith(color: primary),
                  ),
                  const SizedBox(height: 12),
                ],
                _buildAyahCard(context, controller, ayah, text),
              ],
            );
          },
        );
      }),
    );
  }

  Widget _buildAyahCard(
    BuildContext context,
    QuranTafsirScreenController controller,
    dynamic ayah,
    String? text,
  ) {
    final isDark = context.isDarkMode;
    final primary = isDark ? AppColor.primaryColorDark : AppColor.primaryColor;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColor.borderColorDark : AppColor.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Ayat ${ayah.ayahNumber}',
              style: pBold12.copyWith(color: primary),
            ),
          ),
          const SizedBox(height: 12),
          Obx(
            () => SelectableText(
              (text != null && text.isNotEmpty)
                  ? text
                  : 'Tafsir belum tersedia untuk ayat ini.',
              style: pRegular14.copyWith(
                fontSize: controller.fontSize.value,
                height: 1.7,
                fontStyle: (text != null && text.isNotEmpty)
                    ? FontStyle.normal
                    : FontStyle.italic,
                color: (text != null && text.isNotEmpty)
                    ? Theme.of(context).colorScheme.onSurface
                    : AppColor.globalTextSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(
    BuildContext context, {
    required IconData icon,
    required String text,
    VoidCallback? onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColor.globalTextSecondary),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: pRegular14.copyWith(color: AppColor.globalTextSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
            ],
          ],
        ),
      ),
    );
  }

  void _showFontSizeSheet(
    BuildContext context,
    QuranTafsirScreenController controller,
  ) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Ukuran Font Tafsir', style: pSemiBold16),
                Obx(
                  () => Text(
                    '${controller.fontSize.value.toInt()} pt',
                    style: pBold14.copyWith(
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  onPressed: () =>
                      controller.changeFontSize(controller.fontSize.value - 1),
                  icon: const Icon(Icons.remove_circle_outline),
                  color: Theme.of(context).primaryColor,
                ),
                Expanded(
                  child: Obx(
                    () => Slider(
                      value: controller.fontSize.value,
                      min: 12,
                      max: 24,
                      divisions: 12,
                      label: '${controller.fontSize.value.toInt()}',
                      activeColor: Theme.of(context).primaryColor,
                      onChanged: controller.changeFontSize,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      controller.changeFontSize(controller.fontSize.value + 1),
                  icon: const Icon(Icons.add_circle_outline),
                  color: Theme.of(context).primaryColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
