import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/models/arabic_learning/arabic_lesson_model.dart';
import 'package:quran_app/routes/app_routes.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quiz_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quran_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';
import 'package:quran_app/theme/font.dart';

/// The material of a lesson, one block per page. Route argument: the lesson id;
/// the blocks come from the already loaded lesson detail.
class ArabicMaterialScreen extends StatefulWidget {
  const ArabicMaterialScreen({super.key});

  @override
  State<ArabicMaterialScreen> createState() => _ArabicMaterialScreenState();
}

class _ArabicMaterialScreenState extends State<ArabicMaterialScreen> {
  final ArabicQuranController controller = Get.find<ArabicQuranController>();
  late final int lessonId = Get.arguments as int;
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() => _pages.nextPage(
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
  );

  /// Replaces this screen, so leaving the quiz lands on the lesson intro.
  void _startQuiz(ArabicQuizMode mode) {
    Get.offNamed(
      Routes.arabicQuiz,
      arguments: {'lessonId': lessonId, 'mode': mode},
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final scheme = context.theme.colorScheme;

    return Obx(() {
      final detail = controller.lessonDetail.value;
      if (detail == null ||
          detail.lesson.id != lessonId ||
          detail.contents.isEmpty) {
        return Scaffold(
          backgroundColor: scheme.surface,
          appBar: arabicAppBar(context, 'Materi'),
          body: const ArabicEmptyState(
            title: 'Belum ada materi',
            subtitle: 'Materi pelajaran ini sedang disiapkan.',
          ),
        );
      }

      final total = detail.contents.length;
      final last = _index >= total - 1;

      return Scaffold(
        backgroundColor: scheme.surface,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Tutup',
                      icon: Icon(LucideIcons.x, color: p.muted),
                      onPressed: () => Get.back(),
                    ),
                    Expanded(
                      child: ArabicProgressBar(
                        value: (_index + 1) / total,
                        height: 14,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${_index + 1}/$total',
                      style: pBold12.copyWith(color: p.muted),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: total,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) =>
                      _Page(content: detail.contents[i], first: i == 0),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: _footer(detail, last),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _footer(ArabicLessonDetail detail, bool last) {
    if (!last) return ArabicButton(label: 'LANJUT', onPressed: _next);

    final hasMain = detail.mainCount > 0;
    final hasPractice = detail.practiceCount > 0;
    if (!hasMain && !hasPractice) {
      return ArabicButton(label: 'SELESAI', onPressed: () => Get.back());
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ArabicButton(
          label: hasMain ? 'MULAI KUIS' : 'MULAI LATIHAN',
          icon: LucideIcons.play,
          onPressed: () => _startQuiz(
            hasMain ? ArabicQuizMode.main : ArabicQuizMode.practice,
          ),
        ),
        if (hasMain && hasPractice)
          ArabicTextAction(
            label: 'Latihan dulu',
            onTap: () => _startQuiz(ArabicQuizMode.practice),
          ),
      ],
    );
  }
}

/// One material block; layout depends on its type.
class _Page extends StatelessWidget {
  final ArabicContent content;
  final bool first;
  const _Page({required this.content, required this.first});

  bool _has(String? value) => value != null && value.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final insight = content.type == 'insight';
    final vocab = content.type == 'vocab_card';
    final centered = vocab || content.type == 'verse';
    final align = centered ? TextAlign.center : TextAlign.start;
    final accent = insight ? p.amberText : p.primaryText;

    final (label, icon) = switch (content.type) {
      'vocab_card' => ('KARTU KATA', LucideIcons.languages),
      'verse' => ('CONTOH AYAT', LucideIcons.bookOpen),
      'insight' => ('TAHUKAH KAMU?', LucideIcons.lightbulb),
      _ => ('MATERI', LucideIcons.fileText),
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: arabicCardDecoration(
              context,
              border: insight ? p.amber.withValues(alpha: 0.5) : null,
              fill: insight ? p.amberTint : null,
              radius: 28,
              lift: 6,
            ),
            child: Column(
              crossAxisAlignment: centered
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: centered ? Alignment.center : Alignment.centerLeft,
                  child: ArabicChip(label: label, icon: icon, color: accent),
                ),
                if (_has(content.image)) ...[
                  const SizedBox(height: 14),
                  ArabicImage(url: content.image!, height: 160),
                ],
                if (_has(content.title)) ...[
                  const SizedBox(height: 14),
                  Text(content.title!, style: pBold16, textAlign: align),
                ],
                if (_has(content.arabicText)) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      content.arabicText!,
                      style: arabicTextStyle(
                        size: vocab ? 48 : 28,
                        color: accent,
                      ),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                ],
                if (_has(content.transliteration)) ...[
                  const SizedBox(height: 8),
                  Text(
                    content.transliteration!,
                    style: vocab ? pBold18 : pSemiBold12,
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_has(content.translation)) ...[
                  const SizedBox(height: 6),
                  Text(
                    content.translation!,
                    style: pMedium14.copyWith(color: p.muted, height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_has(content.reference)) ...[
                  const SizedBox(height: 6),
                  Text(
                    content.reference!,
                    style: pBold10.copyWith(color: p.muted),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (_has(content.body)) ...[
                  const SizedBox(height: 12),
                  Text(
                    content.body!,
                    style: pMedium14.copyWith(height: 1.6),
                    textAlign: align,
                  ),
                ],
                if (_has(content.audio)) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: ArabicAudioButton(url: content.audio!, size: 64),
                  ),
                ],
              ],
            ),
          ),
          if (first) ...[
            const SizedBox(height: 20),
            NunaSays(
              pose: NunaPose.senang,
              text: _has(content.audio)
                  ? 'Tekan speaker, lalu tirukan bacaannya.'
                  : 'Baca pelan-pelan, lalu lanjut ya.',
              nunaWidth: 80,
            ),
          ],
        ],
      ),
    );
  }
}
