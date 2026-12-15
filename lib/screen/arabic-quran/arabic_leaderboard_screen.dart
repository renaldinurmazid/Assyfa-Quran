import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/models/arabic_learning/arabic_leaderboard_model.dart';
import 'package:quran_app/screen/arabic-quran/arabic_leaderboard_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';
import 'package:quran_app/theme/font.dart';

/// XP ranking of all learners in the Arabic course: a podium for the top three,
/// the rest as a list and the caller's own standing pinned below.
class ArabicLeaderboardScreen extends StatefulWidget {
  const ArabicLeaderboardScreen({super.key});

  @override
  State<ArabicLeaderboardScreen> createState() =>
      _ArabicLeaderboardScreenState();
}

class _ArabicLeaderboardScreenState extends State<ArabicLeaderboardScreen> {
  final controller = Get.put(ArabicLeaderboardController());
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.extentAfter < 300) controller.loadMore();
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: context.theme.colorScheme.surface,
        body: Column(
          children: [
            Container(
              color: p.primary,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Row(
                    children: [
                      ArabicCircleButton(
                        icon: LucideIcons.arrowLeft,
                        tooltip: 'Kembali',
                        background: Colors.white.withValues(alpha: 0.18),
                        color: Colors.white,
                        onTap: () => Get.back(),
                      ),
                      Expanded(
                        child: Text(
                          'Peringkat',
                          style: pBold16.copyWith(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.refreshBoard,
                child: Obx(() => _list(context)),
              ),
            ),
          ],
        ),
        bottomNavigationBar: Obx(() {
          final me = controller.myStat.value;
          if (me == null) return const SizedBox.shrink();
          return _MyRank(stat: me);
        }),
      ),
    );
  }

  Widget _list(BuildContext context) {
    final p = ArabicPalette.of(context);

    if (controller.isLoading.value && controller.entries.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: const [
          ArabicShimmerBox(height: 200),
          ArabicShimmerBox(height: 64),
          ArabicShimmerBox(height: 64),
          ArabicShimmerBox(height: 64),
        ],
      );
    }

    if (controller.entries.isEmpty) {
      final failed = controller.failed.value;
      return ArabicEmptyState(
        pose: failed ? NunaPose.tidur : NunaPose.senang,
        title: failed ? 'Leaderboard belum bisa dimuat' : 'Belum ada peringkat',
        subtitle: failed
            ? 'Periksa koneksi internet, lalu coba lagi.'
            : 'Selesaikan pelajaran untuk mendapat XP dan masuk peringkat.',
        onRetry: failed ? controller.refreshBoard : null,
      );
    }

    final myId = controller.myStat.value?.userId;
    final top = controller.entries.take(3).toList();
    final rest = controller.entries.skip(3).toList();

    return ListView(
      controller: scroll,
      physics: const AlwaysScrollableScrollPhysics(
        parent: ClampingScrollPhysics(),
      ),
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        _Podium(top: top, myId: myId),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${controller.total.value} pelajar',
                style: pBold12.copyWith(color: p.muted),
              ),
              const SizedBox(height: 10),
              for (final entry in rest)
                _EntryTile(entry: entry, isMe: entry.userId == myId),
              if (controller.isLoadingMore.value)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Podium extends StatelessWidget {
  final List<ArabicLeaderboardEntry> top;
  final int? myId;
  const _Podium({required this.top, required this.myId});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);

    // Second place on the left, first in the middle, third on the right.
    Widget column(int i) {
      if (i >= top.length) return const Expanded(child: SizedBox.shrink());
      final entry = top[i];
      final first = i == 0;

      return Expanded(
        child: Column(
          children: [
            _Avatar(entry: entry, size: first ? 66 : 54, ring: Colors.white),
            const SizedBox(height: 6),
            Text(
              entry.userId == myId ? '${entry.name} (kamu)' : entry.name,
              style: pBold12.copyWith(color: Colors.white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${entry.totalXp} XP',
              style: pSemiBold10.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              height: const [100.0, 72.0, 56.0][i],
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: first ? p.amber : Colors.white.withValues(alpha: 0.18),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Text(
                '${entry.rank ?? i + 1}',
                style: pBold24.copyWith(color: Colors.white, fontSize: 30),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      decoration: BoxDecoration(
        color: p.primary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          column(1),
          const SizedBox(width: 10),
          column(0),
          const SizedBox(width: 10),
          column(2),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  final ArabicLeaderboardEntry entry;
  final bool isMe;
  const _EntryTile({required this.entry, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: arabicCardDecoration(
        context,
        border: isMe ? p.primary : null,
        fill: isMe ? p.primaryTint : null,
        radius: 18,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '${entry.rank ?? '-'}',
              textAlign: TextAlign.center,
              style: pBold14.copyWith(color: isMe ? p.primaryText : p.muted),
            ),
          ),
          const SizedBox(width: 8),
          _Avatar(entry: entry, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isMe ? '${entry.name} (kamu)' : entry.name,
              style: pBold14,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Icon(LucideIcons.zap, size: 14, color: p.amber),
          const SizedBox(width: 3),
          Text(
            '${entry.totalXp}',
            style: pBold14.copyWith(color: p.primaryText),
          ),
        ],
      ),
    );
  }
}

/// The caller's own standing, pinned below the list.
class _MyRank extends StatelessWidget {
  final ArabicLeaderboardEntry stat;
  const _MyRank({required this.stat});

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final ranked = stat.rank != null;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _EntryTile(entry: stat, isMe: true),
            Text(
              ranked
                  ? 'Peringkat kamu #${stat.rank}'
                  : 'Selesaikan pelajaran untuk mendapat XP',
              style: pSemiBold10.copyWith(color: p.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final ArabicLeaderboardEntry entry;
  final double size;
  final Color? ring;
  const _Avatar({required this.entry, required this.size, this.ring});

  static const _colors = [
    Color(0xFF6C8CD5),
    Color(0xFFD9822B),
    Color(0xFFB5679A),
    Color(0xFF5B9E8F),
    Color(0xFF8B6FC4),
    Color(0xFFC2694E),
  ];

  @override
  Widget build(BuildContext context) {
    final initial = entry.name.isEmpty ? '?' : entry.name[0].toUpperCase();
    final fallback = Center(
      child: Text(
        initial,
        style: pBold16.copyWith(color: Colors.white, fontSize: size * 0.4),
      ),
    );
    final url = entry.profilePicture;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _colors[entry.userId % _colors.length],
      ),
      foregroundDecoration: ring == null
          ? null
          : BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ring!, width: 3),
            ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url.isEmpty
          ? fallback
          : CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => fallback,
              placeholder: (_, __) => fallback,
            ),
    );
  }
}
