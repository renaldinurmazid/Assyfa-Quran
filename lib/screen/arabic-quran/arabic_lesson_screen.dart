import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/models/arabic_learning/arabic_lesson_model.dart';
import 'package:quran_app/routes/app_routes.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quran_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';
import 'package:quran_app/theme/font.dart';

/// Lessons of one level. Route argument: the level id.
class ArabicLessonScreen extends StatefulWidget {
  const ArabicLessonScreen({super.key});

  @override
  State<ArabicLessonScreen> createState() => _ArabicLessonScreenState();
}

class _ArabicLessonScreenState extends State<ArabicLessonScreen> {
  final ArabicQuranController controller = Get.find<ArabicQuranController>();
  late final int levelId = Get.arguments as int;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchLessons(levelId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: arabicAppBar(context, 'Daftar Pelajaran'),
      body: RefreshIndicator(
        onRefresh: () => controller.fetchLessons(levelId),
        child: Obx(() {
          final data = controller.levelLessons.value;

          if (data == null || data.levelId != levelId) {
            if (controller.isLoadingLessons.value) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: const [
                  ArabicShimmerBox(height: 180),
                  ArabicShimmerBox(height: 90),
                  ArabicShimmerBox(height: 90),
                  ArabicShimmerBox(height: 90),
                ],
              );
            }
            return const ArabicEmptyState(
              title: 'Pelajaran belum bisa dimuat',
              subtitle: 'Tarik layar ke bawah untuk mencoba lagi.',
            );
          }

          // The lesson to continue with: first one that is open and unfinished.
          final current = data.lessons
              .where((l) => !l.isLocked && !l.isCompleted)
              .firstOrNull;
          final done = data.lessons.where((l) => l.isCompleted).length;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              ArabicReveal(
                child: _LevelHeader(data: data, done: done),
              ),
              const SizedBox(height: 16),
              if (data.lessons.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: NunaSays(
                    pose: NunaPose.tidur,
                    text: 'Pelajaran di level ini sedang disiapkan.',
                  ),
                ),
              for (var i = 0; i < data.lessons.length; i++)
                ArabicReveal(
                  delay: i.clamp(0, 4),
                  child: _LessonCard(
                    lesson: data.lessons[i],
                    number: i + 1,
                    isCurrent: identical(data.lessons[i], current),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}

class _LevelHeader extends StatelessWidget {
  final ArabicLevelLessons data;
  final int done;
  const _LevelHeader({required this.data, required this.done});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final total = data.lessons.length;
    final theme = data.themeTitle ?? '';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (theme.isNotEmpty)
            ArabicChip(
              label: theme,
              color: Colors.white,
              background: Colors.white.withValues(alpha: 0.15),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.name,
                      style: pBold22.copyWith(color: Colors.white),
                    ),
                    if (data.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        data.description,
                        style: pMedium12.copyWith(
                          color: Colors.white.withValues(alpha: 0.82),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const NunaView(NunaPose.senang, width: 92),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ArabicProgressBar(
                  value: total > 0 ? done / total : 0,
                  height: 10,
                  color: p.amber,
                  track: Colors.white.withValues(alpha: 0.22),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$done/$total selesai',
                style: pBold12.copyWith(color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final ArabicLesson lesson;
  final int number;
  final bool isCurrent;

  const _LessonCard({
    required this.lesson,
    required this.number,
    required this.isCurrent,
  });

  void _open(BuildContext context) {
    if (lesson.isLocked) {
      showArabicLockedSheet(
        context,
        message:
            'Selesaikan pelajaran sebelumnya untuk membuka "${lesson.title}".',
      );
      return;
    }
    Get.toNamed(Routes.arabicLessonDetail, arguments: lesson.id);
  }

  String get _meta => [
    if (lesson.isReviewLesson) 'Review',
    '${lesson.totalQuizzes} soal',
    if (lesson.durationMinutes > 0) '${lesson.durationMinutes} menit',
    if (lesson.attempts > 0)
      'Skor ${lesson.score}'
    else if (lesson.maxXp > 0)
      '${lesson.maxXp} XP',
  ].join('  •  ');

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final locked = lesson.isLocked;
    final done = lesson.isCompleted;

    final (badge, edge, content) = locked
        ? (
            p.disabled,
            p.disabled,
            Icon(LucideIcons.lock, size: 20, color: p.disabledText),
          )
        : done
        ? (
            p.primary,
            p.primaryShade,
            const Icon(LucideIcons.check, size: 22, color: Colors.white),
          )
        : (
            isCurrent ? p.amber : p.primaryTint,
            isCurrent ? p.amberShade : p.line,
            Text(
              '$number',
              style: pBold18.copyWith(
                color: isCurrent ? Colors.white : p.primaryText,
              ),
            ),
          );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _open(context),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: arabicCardDecoration(
            context,
            border: isCurrent ? p.amber : null,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: badge,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: edge, offset: const Offset(0, 3)),
                      ],
                    ),
                    child: content,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lesson.title,
                          style: pBold14.copyWith(
                            color: locked ? p.muted : p.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(_meta, style: pMedium10.copyWith(color: p.muted)),
                        if (lesson.description.isNotEmpty)
                          Text(
                            lesson.description,
                            style: pMedium10.copyWith(color: p.muted),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  if (!locked)
                    Icon(LucideIcons.chevronRight, size: 18, color: p.muted),
                ],
              ),
              if (isCurrent) ...[
                const SizedBox(height: 14),
                ArabicButton(
                  label: lesson.status == 'not_started' ? 'MULAI' : 'LANJUTKAN',
                  style: ArabicButtonStyle.amber,
                  height: 44,
                  onPressed: () => _open(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
