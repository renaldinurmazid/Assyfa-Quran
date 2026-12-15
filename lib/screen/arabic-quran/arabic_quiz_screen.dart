import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/models/arabic_learning/arabic_quiz_model.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quiz_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quiz_results.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quiz_widgets.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';
import 'package:quran_app/theme/font.dart';

/// Plays a quiz session.
/// Route arguments: `{'lessonId': int, 'mode': ArabicQuizMode}`.
class ArabicQuizScreen extends StatefulWidget {
  const ArabicQuizScreen({super.key});

  @override
  State<ArabicQuizScreen> createState() => _ArabicQuizScreenState();
}

class _ArabicQuizScreenState extends State<ArabicQuizScreen> {
  // Owned here (not by a route binding) so replacing this route with another
  // quiz never shares or prematurely deletes the controller.
  late final String _tag = UniqueKey().toString();
  late final ArabicQuizController c;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments as Map;
    c = Get.put(
      ArabicQuizController(
        lessonId: args['lessonId'] as int,
        mode: args['mode'] as ArabicQuizMode,
      ),
      tag: _tag,
    );
  }

  @override
  void dispose() {
    Get.delete<ArabicQuizController>(tag: _tag);
    super.dispose();
  }

  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const NunaView(NunaPose.semangat, width: 96),
        title: Text('Keluar dari kuis?', style: pSemiBold16),
        content: Text(
          'Jawaban yang belum dikirim tidak akan tersimpan.',
          style: pRegular12,
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Lanjut Belajar', style: pSemiBold14),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Keluar',
              style: pSemiBold14.copyWith(
                color: ArabicPalette.of(context).dangerText,
              ),
            ),
          ),
        ],
      ),
    );
    if (leave == true) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.theme.colorScheme;

    return Obx(() {
      final inProgress =
          !c.isLoading.value && c.quizzes.isNotEmpty && !c.isFinished;

      return PopScope(
        canPop: !inProgress || c.results.isEmpty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmExit();
        },
        child: Scaffold(
          backgroundColor: scheme.surface,
          body: _body(context, inProgress),
        ),
      );
    });
  }

  Widget _body(BuildContext context, bool inProgress) {
    final p = ArabicPalette.of(context);

    if (c.submitResult.value != null) return ArabicSubmitResultView(c: c);
    if (c.practiceFinished.value) return ArabicPracticeResultView(c: c);

    final close = IconButton(
      tooltip: 'Tutup',
      icon: Icon(LucideIcons.x, color: p.muted),
      onPressed: () =>
          inProgress && c.results.isNotEmpty ? _confirmExit() : Get.back(),
    );

    if (!inProgress) {
      final review = c.mode.value == ArabicQuizMode.review;
      return SafeArea(
        child: Column(
          children: [
            Align(alignment: Alignment.centerLeft, child: close),
            Expanded(
              child: c.isLoading.value
                  ? Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: p.primaryText,
                      ),
                    )
                  : ArabicEmptyState(
                      pose: review ? NunaPose.gembira : NunaPose.tidur,
                      title: review
                          ? 'Tidak ada soal yang perlu diulang'
                          : 'Belum ada pertanyaan',
                      subtitle: review
                          ? 'Semua soal sudah kamu jawab dengan benar.'
                          : 'Soal untuk pelajaran ini sedang disiapkan.',
                    ),
            ),
          ],
        ),
      );
    }

    final quiz = c.current!;
    final total = c.quizzes.length;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
            child: Row(
              children: [
                close,
                Expanded(
                  // Counts answered questions so the bar is full only after
                  // the last check.
                  child: Obx(
                    () => ArabicProgressBar(
                      value: c.results.length / total,
                      height: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Obx(
                  () => Text(
                    '${(c.index.value + 1).clamp(1, total)}/$total',
                    style: pBold12.copyWith(color: p.muted),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              // A new key per question starts it at the top again.
              key: ValueKey(quiz.id),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: ArabicQuestionView(controller: c, quiz: quiz),
            ),
          ),
          _BottomBar(c: c, quiz: quiz),
        ],
      ),
    );
  }
}

/// "PERIKSA" button; turns into the feedback sheet once the answer is checked.
class _BottomBar extends StatelessWidget {
  final ArabicQuizController c;
  final ArabicQuiz quiz;

  const _BottomBar({required this.c, required this.quiz});

  @override
  Widget build(BuildContext context) => Obx(() => _bar(context));

  Widget _bar(BuildContext context) {
    final result = c.results[quiz.id];
    final checked = result != null;
    final busy = c.isChecking.value || c.isSubmitting.value;
    final enabled = !busy && (checked || c.hasAnswer(quiz));

    final label = !checked
        ? 'PERIKSA'
        : c.isLast
        ? (c.mode.value == ArabicQuizMode.practice
              ? 'SELESAI'
              : 'KIRIM JAWABAN')
        : 'LANJUT';

    final button = ArabicButton(
      label: label,
      busy: busy,
      style: !checked
          ? ArabicButtonStyle.primary
          : result.isCorrect
          ? ArabicButtonStyle.success
          : ArabicButtonStyle.danger,
      onPressed: enabled ? (checked ? c.next : c.check) : null,
    );

    if (checked) {
      return ArabicFeedback(quiz: quiz, result: result, action: button);
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
        child: button,
      ),
    );
  }
}
