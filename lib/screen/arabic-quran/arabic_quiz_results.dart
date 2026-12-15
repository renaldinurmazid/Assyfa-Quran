import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/routes/app_routes.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quiz_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quiz_widgets.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';
import 'package:quran_app/theme/font.dart';

/// Scrollable content with the actions pinned below. [celebrate] paints the
/// whole screen green with confetti.
class _ResultScaffold extends StatelessWidget {
  final bool celebrate;
  final NunaPose pose;
  final List<Widget> body;
  final List<Widget> actions;

  const _ResultScaffold({
    required this.pose,
    required this.body,
    required this.actions,
    this.celebrate = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    // Short phones get a smaller mascot so the score stays in view.
    final scale = MediaQuery.sizeOf(context).height < 700 ? 0.65 : 1.0;
    final halo = celebrate ? Colors.white.withValues(alpha: 0.95) : p.amberTint;

    return ColoredBox(
      color: celebrate ? p.primary : context.theme.colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  children: [
                    SizedBox(
                      height: 230 * scale,
                      width: double.infinity,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (celebrate) const _Confetti(),
                          Container(
                            width: 190 * scale,
                            height: 190 * scale,
                            decoration: BoxDecoration(
                              color: halo,
                              shape: BoxShape.circle,
                            ),
                          ),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.6, end: 1),
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.elasticOut,
                            builder: (_, scale, child) =>
                                Transform.scale(scale: scale, child: child),
                            child: NunaView(pose, width: 196 * scale),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < body.length; i++)
                      ArabicReveal(delay: i.clamp(0, 4), child: body[i]),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(children: actions),
            ),
          ],
        ),
      ),
    );
  }
}

class _Confetti extends StatelessWidget {
  const _Confetti();

  /// Horizontal and vertical position (-1..1), colour and angle of each piece.
  static const _pieces = [
    (-0.92, -0.85, Color(0xFFF5B014), 0.35),
    (-0.6, -0.2, Color(0xFF7FD1A8), -0.6),
    (0.78, -0.7, Color(0xFFFFFFFF), 0.7),
    (0.95, 0.15, Color(0xFFF5B014), -0.35),
    (-0.95, 0.4, Color(0xFFFFFFFF), 1.05),
    (0.65, 0.65, Color(0xFF7FD1A8), 0.26),
    (-0.35, -0.95, Color(0xFFFF9F8A), -0.9),
    (0.38, -1.0, Color(0xFFF5B014), 1.2),
    (-0.72, 0.9, Color(0xFFF5B014), 0.5),
    (0.88, 0.92, Color(0xFFFF9F8A), -0.2),
  ];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutBack,
        builder: (_, t, __) => Stack(
          children: [
            for (final (x, y, color, angle) in _pieces)
              Align(
                alignment: Alignment(x * t, y * t),
                child: Transform.rotate(
                  angle: angle * (2 - t),
                  child: Container(
                    width: 10,
                    height: 18,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Coloured frame with a caption on top and the value counting up inside.
class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final String prefix;
  final String suffix;
  final Color color;

  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.prefix = '',
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
          // Keeps the green card visible on the green screen.
          border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              // Kept on one line so the three frames stay the same height.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: pBold10.copyWith(color: Colors.white),
                ),
              ),
            ),
            Container(
              height: 56,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: p.muted),
                    const SizedBox(width: 6),
                    TweenAnimationBuilder<int>(
                      tween: IntTween(begin: 0, end: value),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => Text(
                        '$prefix$v$suffix',
                        style: pBold20.copyWith(color: p.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool onGreen;
  const _Title(this.title, this.subtitle, {this.onGreen = false});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Text(
            title,
            style: pBold24.copyWith(color: onGreen ? Colors.white : p.ink),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: pMedium14.copyWith(
              color: onGreen ? Colors.white.withValues(alpha: 0.85) : p.muted,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// The questions answered wrong in this session, with their right answers.
class _Missed extends StatelessWidget {
  final ArabicQuizController c;
  const _Missed(this.c);

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final rows = <Widget>[];

    for (final quiz in c.quizzes) {
      final result = c.results[quiz.id];
      if (result == null || result.isCorrect) continue;
      final answer = arabicCorrectAnswerText(quiz, result) ?? '';
      final arabic = quiz.arabicText ?? '';

      rows.add(
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(14),
          decoration: arabicCardDecoration(context, radius: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (quiz.question.isNotEmpty)
                Text(quiz.question, style: pBold12.copyWith(height: 1.5)),
              if (arabic.isNotEmpty)
                Text(
                  arabic,
                  style: arabicTextStyle(size: 22, color: p.ink),
                  textDirection: TextDirection.rtl,
                ),
              if (answer.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  answer,
                  style: arabicContains(answer)
                      ? arabicTextStyle(size: 20, color: p.primaryText)
                      : pSemiBold12.copyWith(color: p.primaryText, height: 1.5),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

/// End of a practice run: local tally only, nothing was saved.
class ArabicPracticeResultView extends StatelessWidget {
  final ArabicQuizController c;
  const ArabicPracticeResultView({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final total = c.quizzes.length;
    final correct = c.correctCount;
    final pct = total == 0 ? 0 : (correct * 100 / total).round();

    return _ResultScaffold(
      pose: correct == total ? NunaPose.gembira : NunaPose.semangat,
      body: [
        _Title(
          'Latihan Selesai!',
          'Latihan tidak mempengaruhi nilai dan XP. Siap mengerjakan kuis utama?',
        ),
        Row(
          children: [
            _Stat(
              icon: LucideIcons.target,
              label: 'SKOR',
              value: pct,
              color: p.primary,
            ),
            const SizedBox(width: 10),
            _Stat(
              icon: LucideIcons.check,
              label: 'BENAR',
              value: correct,
              color: p.success,
            ),
            const SizedBox(width: 10),
            _Stat(
              icon: LucideIcons.x,
              label: 'SALAH',
              value: total - correct,
              color: p.danger,
            ),
          ],
        ),
        _Missed(c),
      ],
      actions: [
        ArabicButton(
          label: 'MULAI KUIS UTAMA',
          icon: LucideIcons.play,
          onPressed: () => c.start(ArabicQuizMode.main),
        ),
        ArabicTextAction(
          label: 'Ulangi Latihan',
          onTap: () => c.start(ArabicQuizMode.practice),
        ),
        ArabicTextAction(label: 'Kembali ke Pelajaran', onTap: Get.back),
      ],
    );
  }
}

/// End of a main/review run: the server's verdict.
class ArabicSubmitResultView extends StatelessWidget {
  final ArabicQuizController c;
  const ArabicSubmitResultView({super.key, required this.c});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final r = c.submitResult.value!;
    final celebrate = !r.reviewRequired && (r.justCompleted || r.completed);
    final review = r.mode == 'review';

    final (title, subtitle) = r.justCompleted
        ? ('Pelajaran Selesai!', 'Alhamdulillah, kamu sudah menuntaskannya.')
        : r.reviewRequired
        ? (
            'Ayo perbaiki yang salah',
            'Jawab benar semua soal yang salah untuk menyelesaikan pelajaran ini.',
          )
        : r.completed
        ? ('Bagus, tetap berlatih!', 'Mengulang membuat ingatan makin kuat.')
        : (
            'Belum lulus',
            'Nilai lulusnya ${r.passScore}. Coba sekali lagi, kamu pasti bisa.',
          );

    final motivation = r.motivationMessage?.trim() ?? '';
    final onScreen = celebrate ? Colors.white : p.muted;

    final VoidCallback? primaryAction;
    final String? primaryLabel;
    final IconData? primaryIcon;
    if (r.reviewRequired) {
      primaryLabel = 'ULANGI SOAL YANG SALAH';
      primaryIcon = LucideIcons.rotateCcw;
      primaryAction = () => c.start(ArabicQuizMode.review);
    } else if (r.justCompleted && r.nextLessonId != null) {
      primaryLabel = 'PELAJARAN BERIKUTNYA';
      primaryIcon = LucideIcons.arrowRight;
      primaryAction = () {
        Get.back();
        Get.offNamed(Routes.arabicLessonDetail, arguments: r.nextLessonId);
      };
    } else if (!r.passed) {
      primaryLabel = 'KERJAKAN KUIS LAGI';
      primaryIcon = LucideIcons.play;
      primaryAction = () => c.start(ArabicQuizMode.main);
    } else {
      primaryLabel = null;
      primaryIcon = null;
      primaryAction = null;
    }

    return _ResultScaffold(
      celebrate: celebrate,
      pose: celebrate ? NunaPose.gembira : NunaPose.semangat,
      body: [
        _Title(title, subtitle, onGreen: celebrate),
        Row(
          children: [
            _Stat(
              icon: LucideIcons.zap,
              label: 'XP DIDAPAT',
              value: r.xpAwarded,
              prefix: '+',
              color: p.amberShade,
            ),
            const SizedBox(width: 10),
            _Stat(
              icon: LucideIcons.target,
              label: review ? 'SKOR TERBAIK' : 'SKOR',
              value: review ? r.bestScore : r.score,
              color: p.primary,
            ),
            const SizedBox(width: 10),
            if (r.wrongCount == 0 || celebrate)
              _Stat(
                icon: LucideIcons.check,
                label: 'BENAR',
                value: r.correctCount,
                suffix: '/${r.total}',
                color: p.success,
              )
            else
              _Stat(
                icon: LucideIcons.x,
                label: 'SALAH',
                value: r.wrongCount,
                color: p.danger,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            'Total XP kamu: ${r.totalXp}',
            style: pBold12.copyWith(color: onScreen),
          ),
        ),
        if (r.levelCompleted)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ArabicChip(
              label: 'Level selesai!',
              icon: LucideIcons.medal,
              color: p.amberText,
              background: p.amberTint,
            ),
          ),
        if (r.justCompleted && motivation.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: celebrate
                  ? Colors.white.withValues(alpha: 0.13)
                  : p.amberTint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.star, size: 20, color: p.amber),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    motivation,
                    style: pSemiBold12.copyWith(
                      color: celebrate ? Colors.white : p.ink,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (!celebrate) _Missed(c),
      ],
      actions: [
        if (primaryLabel != null)
          ArabicButton(
            label: primaryLabel,
            icon: primaryIcon,
            style: celebrate
                ? ArabicButtonStyle.light
                : r.reviewRequired
                ? ArabicButtonStyle.amber
                : ArabicButtonStyle.primary,
            onPressed: primaryAction,
          ),
        ArabicTextAction(
          label: 'Kembali ke Pelajaran',
          color: onScreen,
          onTap: Get.back,
        ),
      ],
    );
  }
}
