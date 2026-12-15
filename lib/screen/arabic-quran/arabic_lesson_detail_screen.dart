import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/models/arabic_learning/arabic_lesson_model.dart';
import 'package:quran_app/routes/app_routes.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quiz_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quran_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';
import 'package:quran_app/theme/font.dart';

/// Lesson intro: Nuna, objectives and the ways to start. The material itself is
/// read card by card in [ArabicMaterialScreen]. Route argument: the lesson id.
class ArabicLessonDetailScreen extends StatefulWidget {
  const ArabicLessonDetailScreen({super.key});

  @override
  State<ArabicLessonDetailScreen> createState() =>
      _ArabicLessonDetailScreenState();
}

class _ArabicLessonDetailScreenState extends State<ArabicLessonDetailScreen> {
  final ArabicQuranController controller = Get.find<ArabicQuranController>();
  late final int lessonId = Get.arguments as int;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchLessonDetail(lessonId);
    });
  }

  void _startQuiz(ArabicQuizMode mode) {
    Get.toNamed(
      Routes.arabicQuiz,
      arguments: {'lessonId': lessonId, 'mode': mode},
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: arabicAppBar(context, 'Pelajaran'),
      body: Obx(() {
        final detail = controller.lessonDetail.value;
        if (detail == null || detail.lesson.id != lessonId) {
          if (controller.isLoadingDetail.value) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                ArabicShimmerBox(height: 200),
                ArabicShimmerBox(height: 90),
                ArabicShimmerBox(height: 160),
              ],
            );
          }
          return ArabicEmptyState(
            title: 'Pelajaran belum bisa dimuat',
            subtitle: 'Periksa koneksi internet, lalu coba lagi.',
            onRetry: () => controller.fetchLessonDetail(lessonId),
          );
        }

        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => controller.fetchLessonDetail(lessonId),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    ArabicReveal(child: _Hero(detail: detail)),
                    ArabicReveal(delay: 1, child: _Stats(detail: detail)),
                    if (detail.objectives.isNotEmpty ||
                        (detail.target?.isNotEmpty ?? false))
                      ArabicReveal(
                        delay: 2,
                        child: _Objectives(detail: detail),
                      ),
                  ],
                ),
              ),
            ),
            _Actions(
              detail: detail,
              onLearn: () =>
                  Get.toNamed(Routes.arabicMaterial, arguments: lessonId),
              onPractice: () => _startQuiz(ArabicQuizMode.practice),
              onMain: () => _startQuiz(ArabicQuizMode.main),
              onReview: () => _startQuiz(ArabicQuizMode.review),
            ),
          ],
        );
      }),
    );
  }
}

class _Hero extends StatelessWidget {
  final ArabicLessonDetail detail;
  const _Hero({required this.detail});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final lesson = detail.lesson;
    final scale = MediaQuery.sizeOf(context).height < 700 ? 0.7 : 1.0;
    final trail = [
      detail.themeTitle,
      detail.levelName,
      if (lesson.isReviewLesson) 'Review',
    ].where((e) => e.isNotEmpty).join(' • ');

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 170 * scale,
              height: 170 * scale,
              decoration: BoxDecoration(color: p.mint, shape: BoxShape.circle),
            ),
            NunaView(NunaPose.senang, width: 176 * scale),
          ],
        ),
        const SizedBox(height: 12),
        if (trail.isNotEmpty)
          ArabicChip(
            label: trail,
            color: p.primaryText,
            background: p.primaryTint,
          ),
        const SizedBox(height: 8),
        Text(lesson.title, style: pBold22, textAlign: TextAlign.center),
        if (lesson.description.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            lesson.description,
            style: pMedium12.copyWith(color: p.muted, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  final ArabicLessonDetail detail;
  const _Stats({required this.detail});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final lesson = detail.lesson;
    final green = (p.primaryText, p.primaryTint);
    final amber = (p.amberText, p.amberTint);

    final stats = [
      if (lesson.durationMinutes > 0)
        (LucideIcons.clock, '${lesson.durationMinutes}', 'menit', green),
      (LucideIcons.target, '${detail.passScore}', 'skor lulus', green),
      if (lesson.maxXp > 0)
        (LucideIcons.zap, '${lesson.maxXp}', 'XP maks', amber),
      if (lesson.attempts > 0)
        (LucideIcons.trophy, '${lesson.score}', 'skor terbaik', amber),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 4,
                ),
                decoration: BoxDecoration(
                  color: stats[i].$4.$2,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(stats[i].$1, size: 18, color: stats[i].$4.$1),
                    const SizedBox(height: 4),
                    Text(
                      stats[i].$2,
                      style: pBold18.copyWith(color: stats[i].$4.$1),
                    ),
                    Text(
                      stats[i].$3,
                      style: pSemiBold10.copyWith(color: p.muted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Objectives extends StatelessWidget {
  final ArabicLessonDetail detail;
  const _Objectives({required this.detail});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final target = detail.target ?? '';

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: arabicCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (target.isNotEmpty) ...[
            Text('Target', style: pBold12.copyWith(color: p.primaryText)),
            const SizedBox(height: 4),
            Text(target, style: pMedium12.copyWith(height: 1.5)),
            if (detail.objectives.isNotEmpty) const SizedBox(height: 14),
          ],
          if (detail.objectives.isNotEmpty) ...[
            Text(
              'Setelah pelajaran ini kamu bisa',
              style: pBold12.copyWith(color: p.primaryText),
            ),
            const SizedBox(height: 10),
            for (final objective in detail.objectives)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: p.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.check,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        objective,
                        style: pMedium12.copyWith(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  final ArabicLessonDetail detail;
  final VoidCallback onLearn;
  final VoidCallback onPractice;
  final VoidCallback onMain;
  final VoidCallback onReview;

  const _Actions({
    required this.detail,
    required this.onLearn,
    required this.onPractice,
    required this.onMain,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final hasMaterial = detail.contents.isNotEmpty;
    final hasMain = detail.mainCount > 0;
    final hasPractice = detail.practiceCount > 0;
    final hasReview = detail.needReviewCount > 0;
    final mainLabel = detail.lesson.attempts > 0
        ? 'KERJAKAN LAGI'
        : 'MULAI KUIS';

    final buttons = <Widget>[
      if (hasReview)
        ArabicButton(
          label: 'ULANGI ${detail.needReviewCount} SOAL YANG SALAH',
          icon: LucideIcons.rotateCcw,
          style: ArabicButtonStyle.amber,
          onPressed: onReview,
        ),
      if (hasMaterial) ArabicButton(label: 'MULAI BELAJAR', onPressed: onLearn),
    ];

    // Without material the quiz (or practice) is the main action.
    final quizzes = <Widget>[
      if (hasPractice)
        ArabicButton(
          label: 'Latihan',
          icon: LucideIcons.dumbbell,
          style: ArabicButtonStyle.outline,
          onPressed: onPractice,
        ),
      if (hasMain)
        ArabicButton(
          label: mainLabel,
          icon: LucideIcons.play,
          style: hasMaterial
              ? ArabicButtonStyle.outline
              : ArabicButtonStyle.primary,
          onPressed: onMain,
        ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final button in buttons) ...[
              button,
              const SizedBox(height: 8),
            ],
            if (quizzes.isNotEmpty)
              Row(
                children: [
                  for (var i = 0; i < quizzes.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: quizzes[i]),
                  ],
                ],
              )
            else
              Text(
                'Pelajaran ini belum memiliki soal.',
                style: pMedium12.copyWith(color: p.muted),
              ),
          ],
        ),
      ),
    );
  }
}
