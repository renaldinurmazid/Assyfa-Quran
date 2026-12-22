import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/models/arabic_learning/arabic_level_model.dart';
import 'package:quran_app/routes/app_routes.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quran_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';
import 'package:quran_app/theme/font.dart';

/// Learning path: Phase > Theme > Level, drawn as a winding trail of nodes.
class ArabicQuranScreen extends StatelessWidget {
  const ArabicQuranScreen({super.key});

  /// The level Nuna stands next to: the first one that is open, has lessons and is unfinished.
  static ArabicLevel? _currentLevel(List<ArabicPhase> phases) {
    for (final phase in phases) {
      for (final theme in phase.themes) {
        if (theme.isLocked) continue;
        for (final level in theme.levels) {
          // A level without lessons is open but has nothing to continue with.
          if (!level.isLocked && !level.isCompleted && level.totalLessons > 0) {
            return level;
          }
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ArabicQuranController>();
    final scheme = context.theme.colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Obx(() => _TopBar(stats: controller.stats.value)),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.fetchRoadmap,
                child: Obx(() => _body(context, controller)),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Obx(() {
        final stats = controller.stats.value;
        final nextId = stats?.nextLessonId;
        if (stats == null || nextId == null) return const SizedBox.shrink();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: ArabicButton(
              label: stats.completedLessons == 0
                  ? 'MULAI BELAJAR'
                  : 'LANJUTKAN BELAJAR',
              icon: LucideIcons.play,
              onPressed: () =>
                  Get.toNamed(Routes.arabicLessonDetail, arguments: nextId),
            ),
          ),
        );
      }),
    );
  }

  Widget _body(BuildContext context, ArabicQuranController controller) {
    final phases = controller.phases;

    if (controller.isLoadingRoadmap.value && phases.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: const [
          ArabicShimmerBox(height: 150),
          ArabicShimmerBox(height: 240),
          ArabicShimmerBox(height: 150),
        ],
      );
    }

    if (phases.isEmpty) {
      final failed = controller.roadmapFailed.value;
      return ArabicEmptyState(
        title: failed ? 'Materi belum bisa dimuat' : 'Materi segera hadir',
        subtitle: failed
            ? 'Periksa koneksi internet, lalu coba lagi.'
            : 'Materi bahasa Arab sedang disiapkan.',
        onRetry: failed ? controller.fetchRoadmap : null,
      );
    }

    final current = _currentLevel(phases);
    final started = (controller.stats.value?.completedLessons ?? 0) > 0;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        for (var p = 0; p < phases.length; p++) ...[
          _PhaseHeader(phase: phases[p], number: p + 1),
          for (var t = 0; t < phases[p].themes.length; t++)
            if (phases[p].themes[t].isLocked)
              _LockedTheme(theme: phases[p].themes[t], number: t + 1)
            else ...[
              ArabicReveal(
                child: _ThemeBanner(
                  theme: phases[p].themes[t],
                  phase: p + 1,
                  number: t + 1,
                ),
              ),
              _Path(
                levels: phases[p].themes[t].levels,
                current: current,
                cheer: started ? 'Ayo lanjut!' : 'Yuk, mulai!',
              ),
            ],
        ],
      ],
    );
  }
}

// ─── Top bar ────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final ArabicStats? stats;
  const _TopBar({required this.stats});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final stats = this.stats;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          ArabicCircleButton(
            icon: LucideIcons.arrowLeft,
            tooltip: 'Kembali',
            onTap: () => Get.back(),
          ),
          Expanded(
            child: stats == null
                ? Text(
                    'Belajar Bahasa Arab',
                    style: pBold14,
                    textAlign: TextAlign.center,
                  )
                : Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _StatPill(
                        icon: LucideIcons.zap,
                        label: '${stats.totalXp} XP',
                        color: p.amberText,
                        background: p.amberTint,
                        tooltip: 'Total XP',
                      ),
                      _StatPill(
                        icon: LucideIcons.bookCheck,
                        label:
                            '${stats.completedLessons}/${stats.totalLessons}',
                        color: p.primaryText,
                        background: p.primaryTint,
                        tooltip: 'Pelajaran selesai',
                      ),
                    ],
                  ),
          ),
          ArabicCircleButton(
            icon: LucideIcons.trophy,
            tooltip: 'Peringkat',
            background: p.amberTint,
            color: p.amberText,
            onTap: () => Get.toNamed(Routes.arabicLeaderboard),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final String tooltip;

  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label, style: pBold12.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

// ─── Phase and theme ────────────────────────────────────────────────────────

class _PhaseHeader extends StatelessWidget {
  final ArabicPhase phase;
  final int number;
  const _PhaseHeader({required this.phase, required this.number});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final subtitle = phase.subtitle ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FASE $number',
            style: pBold10.copyWith(color: p.primaryText, letterSpacing: 1.2),
          ),
          Text(phase.title, style: pBold20),
          if (subtitle.isNotEmpty)
            Text(subtitle, style: pMedium12.copyWith(color: p.muted)),
        ],
      ),
    );
  }
}

class _ThemeBanner extends StatelessWidget {
  final ArabicTheme theme;
  final int phase;
  final int number;

  const _ThemeBanner({
    required this.theme,
    required this.phase,
    required this.number,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final goal = theme.goal ?? '';
    final soft = Colors.white.withValues(alpha: 0.78);
    const icon = Icon(LucideIcons.bookOpen, size: 22, color: Colors.white);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.primary,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(color: p.primaryShade, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FASE $phase  •  TEMA $number',
                      style: pBold10.copyWith(color: soft),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      theme.title,
                      style: pBold18.copyWith(color: Colors.white),
                    ),
                    if (goal.isNotEmpty)
                      Text(
                        goal,
                        style: pMedium12.copyWith(color: soft),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: theme.icon == null || theme.icon!.isEmpty
                    ? icon
                    : CachedNetworkImage(
                        imageUrl: theme.icon!,
                        width: 26,
                        height: 26,
                        errorWidget: (_, __, ___) => icon,
                      ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ArabicProgressBar(
                  value: theme.progressPct / 100,
                  height: 10,
                  color: p.amber,
                  track: Colors.white.withValues(alpha: 0.22),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${theme.progressPct}%',
                style: pBold12.copyWith(color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LockedTheme extends StatelessWidget {
  final ArabicTheme theme;
  final int number;
  const _LockedTheme({required this.theme, required this.number});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showArabicLockedSheet(
          context,
          message: 'Selesaikan tema sebelumnya untuk membuka "${theme.title}".',
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: arabicCardDecoration(context, radius: 18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.disabled,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(LucideIcons.lock, size: 20, color: p.disabledText),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tema $number: ${theme.title}',
                      style: pBold14.copyWith(color: p.muted),
                    ),
                    Text(
                      'Selesaikan tema sebelumnya untuk membuka',
                      style: pMedium10.copyWith(color: p.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Path ───────────────────────────────────────────────────────────────────

/// Horizontal offsets of consecutive nodes, giving the trail its winding shape.
const _sway = [-64.0, 8.0, 64.0, 8.0];

class _Path extends StatelessWidget {
  final List<ArabicLevel> levels;
  final ArabicLevel? current;
  final String cheer;

  const _Path({
    required this.levels,
    required this.current,
    required this.cheer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Column(
        children: [
          for (var i = 0; i < levels.length; i++)
            _PathRow(
              level: levels[i],
              offset: _sway[i % _sway.length],
              isCurrent: identical(levels[i], current),
              cheer: cheer,
            ),
        ],
      ),
    );
  }
}

class _PathRow extends StatelessWidget {
  final ArabicLevel level;
  final double offset;
  final bool isCurrent;
  final String cheer;

  const _PathRow({
    required this.level,
    required this.offset,
    required this.isCurrent,
    required this.cheer,
  });

  @override
  Widget build(BuildContext context) {
    final node = Transform.translate(
      offset: Offset(offset, 0),
      child: _LevelNode(level: level, isCurrent: isCurrent),
    );
    if (!isCurrent) {
      return Padding(padding: const EdgeInsets.only(bottom: 16), child: node);
    }

    // Nuna takes the side the node leans away from.
    final onRight = offset <= 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 140,
              minWidth: double.infinity,
            ),
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1,
              child: node,
            ),
          ),
          Positioned(
            top: 0,
            left: onRight ? null : 0,
            right: onRight ? 0 : null,
            child: IgnorePointer(
              child: SizedBox(
                width: 100,
                child: Column(
                  children: [
                    ArabicBubble(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        cheer,
                        style: pBold10,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const NunaView(NunaPose.senang),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelNode extends StatelessWidget {
  final ArabicLevel level;
  final bool isCurrent;
  const _LevelNode({required this.level, required this.isCurrent});

  void _open(BuildContext context) {
    if (level.isLocked) {
      showArabicLockedSheet(
        context,
        message: 'Selesaikan level sebelumnya untuk membuka "${level.name}".',
      );
      return;
    }
    Get.toNamed(Routes.arabicLesson, arguments: level.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final locked = level.isLocked;
    final done = level.isCompleted;

    final (fill, shade, iconColor, icon) = locked
        ? (p.disabled, p.disabledShade, p.disabledText, LucideIcons.lock)
        : done
        ? (p.primary, p.primaryShade, Colors.white, LucideIcons.check)
        : isCurrent
        ? (p.amber, p.amberShade, Colors.white, LucideIcons.play)
        : (p.primaryTint, p.line, p.primaryText, LucideIcons.star);

    final fallback = Icon(icon, size: 30, color: iconColor);
    final useAdminIcon = !locked && !done && (level.icon?.isNotEmpty ?? false);

    return Semantics(
      button: true,
      label: locked ? '${level.name}, terkunci' : level.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: SizedBox(
          width: 140,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCurrent
                      ? p.amber.withValues(alpha: 0.22)
                      : Colors.transparent,
                ),
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: shade, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: useAdminIcon
                      ? CachedNetworkImage(
                          imageUrl: level.icon!,
                          width: 32,
                          height: 32,
                          errorWidget: (_, __, ___) => fallback,
                        )
                      : fallback,
                ),
              ),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: Text(
                  level.name,
                  style: pBold12.copyWith(color: locked ? p.muted : p.ink),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!locked && level.totalLessons > 0)
                Text(
                  '${level.completedLessons}/${level.totalLessons} pelajaran',
                  style: pMedium10.copyWith(color: p.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
