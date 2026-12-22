import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/controller/global/auth_controller.dart';
import 'package:quran_app/models/daily_activity/daily_activity_model.dart';
import 'package:quran_app/routes/app_routes.dart';
import 'package:quran_app/screen/daily_activity/daily_activity_controller.dart';
import 'package:quran_app/screen/daily_activity/daily_activity_style.dart';
import 'package:quran_app/screen/daily_activity/text_input_dialog.dart';
import 'package:quran_app/screen/home/home_screen.dart';
import 'package:quran_app/screen/home/home_screen_controller.dart';
import 'package:quran_app/theme/font.dart';
import 'package:shimmer/shimmer.dart';

class DailyActivityScreen extends StatelessWidget {
  const DailyActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (Get.isRegistered<DailyActivityController>()) {
      Get.delete<DailyActivityController>();
    }
    // Jangan membaca Theme/MediaQuery di sini: rebuild akan membuat ulang controller.
    final controller = Get.put(DailyActivityController());
    return _DailyActivityView(controller: controller);
  }
}

class _DailyActivityView extends StatelessWidget {
  final DailyActivityController controller;
  const _DailyActivityView({required this.controller});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);

    return Scaffold(
      backgroundColor: style.background,
      appBar: AppBar(
        backgroundColor: style.background,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 68,
        leadingWidth: 64,
        titleSpacing: 6,
        leading: const DaBackButton(),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aktivitas Harian',
              style: pBold18.copyWith(color: style.text),
            ),
            Obx(
              () => Text(
                daLongDate(DateTime.parse(controller.selectedDate.value)),
                style: pRegular12.copyWith(color: style.muted),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          if (!AuthController.to.isLogin.value) {
            return const _LoginPrompt();
          }
          return RefreshIndicator(
            color: style.accent,
            onRefresh: () => controller.load(silent: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.only(top: 4, bottom: 120),
              children: [
                _ScopeChips(controller: controller),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _Body(controller: controller),
                ),
              ],
            ),
          );
        }),
      ),
      floatingActionButton: Obx(() {
        final day = controller.day.value;
        // Saat daftar kosong, tombol tambah sudah ada di tengah layar.
        if (!AuthController.to.isLogin.value ||
            day == null ||
            !day.canManage ||
            day.activities.isEmpty) {
          return const SizedBox.shrink();
        }
        return FloatingActionButton.extended(
          onPressed: () => _showAddSheet(controller),
          backgroundColor: style.accent,
          foregroundColor: style.onAccent,
          elevation: 3,
          icon: const Icon(LucideIcons.plus, size: 20),
          label: Text('Tambah', style: pBold14.copyWith(color: style.onAccent)),
          shape: const StadiumBorder(),
        );
      }),
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: DaMessage(
          icon: LucideIcons.calendarCheck,
          title: 'Masuk untuk memulai',
          message: 'Catat ibadah harianmu, sendiri atau bersama grup.',
          actionLabel: 'Masuk',
          actionIcon: LucideIcons.logIn,
          onAction: () => Get.dialog(
            const HomeScreen().buildLoginDialog(
              Get.find<HomeScreenController>(),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── pilihan pribadi / grup ──────────────────────────────────────────────────

class _ScopeChips extends StatelessWidget {
  final DailyActivityController controller;
  const _ScopeChips({required this.controller});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Obx(() {
      final groups = controller.myGroups;
      final selected = controller.groupId.value;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
        child: Row(
          spacing: 8,
          children: [
            _chip(
              style,
              'Pribadi',
              LucideIcons.user,
              selected == null,
              () => controller.selectGroup(null),
            ),
            for (final g in groups)
              _chip(
                style,
                g.name,
                LucideIcons.users,
                selected == g.id,
                () => controller.selectGroup(g.id),
              ),
            _chip(
              style,
              'Buat / gabung grup',
              LucideIcons.plus,
              false,
              () => _showGroupActionsSheet(controller),
              isAction: true,
            ),
          ],
        ),
      );
    });
  }

  Widget _chip(
    DaStyle style,
    String label,
    IconData icon,
    bool active,
    VoidCallback onTap, {
    bool isAction = false,
  }) {
    final foreground = active
        ? style.onAccent
        : isAction
        ? style.accent
        : style.muted;
    return Semantics(
      selected: active,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: active
              ? style.accent
              : isAction
              ? style.tint(style.accent)
              : style.card,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: active
                ? style.accent
                : isAction
                ? Colors.transparent
                : style.line,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(icon, size: 15, color: foreground),
                  const SizedBox(width: 7),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: pSemiBold12.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── isi utama ───────────────────────────────────────────────────────────────

class _Body extends StatelessWidget {
  final DailyActivityController controller;
  const _Body({required this.controller});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Obx(() {
      final day = controller.day.value;
      final selectedDate = controller.selectedDate.value;
      if (day == null) {
        if (controller.isLoading.value) return const _Skeleton();
        return DaMessage(
          icon: LucideIcons.wifiOff,
          title: 'Gagal memuat aktivitas',
          message: 'Periksa koneksi internet, lalu coba lagi.',
          actionLabel: 'Coba lagi',
          actionIcon: LucideIcons.refreshCw,
          onAction: controller.load,
        );
      }

      // Data tanggal yang baru dipilih belum datang: redupkan dan kunci isinya
      // agar centang tidak tersimpan ke tanggal yang salah.
      final pending = day.date != selectedDate;
      final isToday = controller.isToday;
      final dateLabel = isToday
          ? 'hari ini'
          : daShortDate(DateTime.parse(selectedDate));

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WeekStrip(
            controller: controller,
            day: day,
            selectedDate: selectedDate,
          ),
          const SizedBox(height: 16),
          IgnorePointer(
            ignoring: pending,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: pending ? 0.45 : 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProgressCard(
                    controller: controller,
                    day: day,
                    isToday: isToday,
                  ),
                  const SizedBox(height: 24),
                  if (day.activities.isEmpty)
                    _EmptyState(controller: controller, day: day)
                  else ...[
                    _SectionHeader(
                      title: 'Ibadah $dateLabel',
                      trailing: '${day.checkedCount}/${day.totalCount}',
                    ),
                    const SizedBox(height: 12),
                    for (final item in day.activities)
                      _ActivityTile(
                        key: ValueKey(item.id),
                        controller: controller,
                        day: day,
                        item: item,
                      ),
                  ],
                  if (day.groupId != null && day.members.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _SectionHeader(
                      title: 'Progres anggota',
                      trailing: '${day.members.length} orang',
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: style.box(),
                      child: Column(
                        children: [
                          for (final (i, m) in day.members.indexed) ...[
                            if (i > 0) Divider(height: 1, color: style.line),
                            _MemberRow(
                              key: ValueKey(m.userId),
                              member: m,
                              activities: day.activities,
                              total: day.totalCount,
                              dateLabel: dateLabel,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String trailing;
  const _SectionHeader({required this.title, required this.trailing});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(title, style: pBold16.copyWith(color: style.text)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: style.tint(style.accent),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(trailing, style: pBold12.copyWith(color: style.accent)),
        ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  final DailyActivityController controller;
  final DailyActivityDay day;
  final String selectedDate;
  const _WeekStrip({
    required this.controller,
    required this.day,
    required this.selectedDate,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: style.box(radius: 24),
      child: Row(
        children: [for (final d in day.week) Expanded(child: _day(style, d))],
      ),
    );
  }

  Widget _day(DaStyle style, DailyActivityWeekDay d) {
    final date = DateTime.parse(d.date);
    final selected = d.date == selectedDate;
    final isToday = d.date == controller.today;
    final progress = d.total == 0 ? 0.0 : (d.checked / d.total).clamp(0.0, 1.0);

    return Semantics(
      selected: selected,
      button: true,
      label: '${daLongDate(date)}, ${d.checked} dari ${d.total} selesai',
      excludeSemantics: true,
      onTap: () => controller.selectDate(d.date),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          controller.selectDate(d.date);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? style.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Text(
                daShortDays[date.weekday - 1],
                style: pSemiBold10.copyWith(
                  color: selected ? style.onAccent : style.muted,
                ),
              ),
              const SizedBox(height: 8),
              // Cincin menunjukkan porsi ibadah yang selesai hari itu.
              SizedBox(
                width: 34,
                height: 34,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 3,
                      strokeCap: StrokeCap.round,
                      color: selected ? style.onAccent : style.accent,
                      backgroundColor: selected
                          ? style.onAccent.withValues(alpha: 0.25)
                          : style.line,
                    ),
                    Center(
                      child: d.isComplete
                          ? Icon(
                              LucideIcons.check,
                              size: 16,
                              color: selected ? style.onAccent : style.accent,
                            )
                          : Text(
                              '${date.day}',
                              style: pBold12.copyWith(
                                color: selected ? style.onAccent : style.text,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // Titik penanda hari ini.
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: !isToday
                      ? Colors.transparent
                      : selected
                      ? style.onAccent
                      : style.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final DailyActivityController controller;
  final DailyActivityDay day;
  final bool isToday;
  const _ProgressCard({
    required this.controller,
    required this.day,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    final total = day.totalCount;
    final done = day.checkedCount;
    final value = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final complete = total > 0 && done >= total;
    final completeDays = day.week.where((d) => d.isComplete).length;

    final headline = total == 0
        ? 'Mulai catat ibadahmu'
        : complete
        ? 'Alhamdulillah, tuntas!'
        : done == 0
        ? (isToday ? 'Bismillah, yuk mulai' : 'Belum ada catatan')
        : value >= 0.5
        ? 'Sedikit lagi!'
        : 'Awal yang baik';

    return DaHeroCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day.groupName ?? 'Ibadah harian saya',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: pSemiBold12.copyWith(
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      headline,
                      style: pBold18.copyWith(color: Colors.white, height: 1.3),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      total == 0
                          ? 'Belum ada aktivitas.'
                          : '$done dari $total ibadah selesai',
                      style: pRegular12.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              _ProgressRing(value: value, complete: complete),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _pill(
                    icon: LucideIcons.flame,
                    iconColor: style.gold,
                    label: '$completeDays/${day.week.length} hari tuntas',
                  ),
                ),
              ),
              if (day.groupId != null)
                Tooltip(
                  message: 'Anggota & kode grup',
                  child: _pill(
                    icon: LucideIcons.users,
                    label: 'Kelola grup',
                    solid: true,
                    solidColor: style.heroColors.last,
                    onTap: () async {
                      await Get.toNamed(
                        Routes.activityGroup,
                        arguments: day.groupId,
                      );
                      controller.refreshGroupsAfterManage();
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required IconData icon,
    required String label,
    Color iconColor = Colors.white,
    bool solid = false,
    Color? solidColor,
    VoidCallback? onTap,
  }) {
    final foreground = solid ? solidColor! : Colors.white;
    return Material(
      color: solid ? Colors.white : Colors.white.withValues(alpha: 0.14),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: solid ? foreground : iconColor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: pSemiBold12.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double value;
  final bool complete;
  const _ProgressRing({required this.value, required this.complete});

  @override
  Widget build(BuildContext context) {
    final color = complete ? DaStyle.of(context).gold : Colors.white;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (_, animated, _) => SizedBox(
        width: 84,
        height: 84,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: animated,
              strokeWidth: 9,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
            ),
            Center(
              child: complete
                  ? Icon(LucideIcons.trophy, size: 30, color: color)
                  : Text(
                      '${(animated * 100).round()}%',
                      style: pBold20.copyWith(color: Colors.white),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final DailyActivityController controller;
  final DailyActivityDay day;
  const _EmptyState({required this.controller, required this.day});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: DaStyle.of(context).box(radius: 24),
      child: DaMessage(
        icon: LucideIcons.sparkles,
        title: 'Belum ada aktivitas',
        message: day.canManage
            ? 'Pilih ibadah yang ingin kamu catat setiap hari.'
            : 'Pembuat grup belum menambahkan aktivitas.',
        actionLabel: day.canManage ? 'Tambah aktivitas' : null,
        actionIcon: LucideIcons.plus,
        onAction: day.canManage ? () => _showAddSheet(controller) : null,
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final DailyActivityController controller;
  final DailyActivityDay day;
  final DailyActivityItem item;
  const _ActivityTile({
    super.key,
    required this.controller,
    required this.day,
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    final checked = item.checked;
    final visual = daVisual(item.icon);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: checked
            ? Color.alphaBlend(style.accent.withValues(alpha: 0.08), style.card)
            : style.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: checked ? style.accent.withValues(alpha: 0.35) : style.line,
        ),
        boxShadow: checked ? const [] : style.shadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                checked: checked,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    controller.toggle(item);
                  },
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      14,
                      14,
                      day.canManage ? 6 : 14,
                      14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: style.tint(visual.color),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            visual.icon,
                            size: 21,
                            color: visual.color,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: pSemiBold14.copyWith(
                                  color: checked ? style.muted : style.text,
                                  decoration: checked
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: style.muted,
                                ),
                              ),
                              if (day.groupId != null) ...[
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Icon(
                                      LucideIcons.star,
                                      size: 12,
                                      color: style.gold,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '+${item.xp} XP',
                                      style: pSemiBold12.copyWith(
                                        color: style.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        _CheckCircle(checked: checked),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (day.canManage)
              PopupMenuButton<String>(
                tooltip: 'Opsi',
                icon: Icon(
                  LucideIcons.ellipsisVertical,
                  size: 18,
                  color: style.muted,
                ),
                color: style.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                onSelected: (v) {
                  if (v == 'edit') _showRenameDialog(controller, item);
                  if (v == 'xp') _showXpDialog(controller, item);
                  if (v == 'delete') _showDeleteDialog(controller, item);
                },
                itemBuilder: (_) => [
                  daMenuItem('edit', LucideIcons.pencil, 'Ubah nama'),
                  if (day.groupId != null)
                    daMenuItem('xp', LucideIcons.star, 'Atur XP'),
                  daMenuItem(
                    'delete',
                    LucideIcons.trash2,
                    'Hapus',
                    color: style.danger,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  final bool checked;
  const _CheckCircle({required this.checked});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? style.accent : Colors.transparent,
        border: Border.all(
          color: checked ? style.accent : style.muted.withValues(alpha: 0.4),
          width: 2,
        ),
      ),
      child: AnimatedScale(
        scale: checked ? 1 : 0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        child: Icon(LucideIcons.check, size: 16, color: style.onAccent),
      ),
    );
  }
}

/// One member's progress. Tap to open what they have not done yet on the selected day.
class _MemberRow extends StatefulWidget {
  final DailyActivityMember member;
  final List<DailyActivityItem> activities;
  final int total;
  final String dateLabel;
  const _MemberRow({
    super.key,
    required this.member,
    required this.activities,
    required this.total,
    required this.dateLabel,
  });

  @override
  State<_MemberRow> createState() => _MemberRowState();
}

class _MemberRowState extends State<_MemberRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    final member = widget.member;
    final total = widget.total;
    final value = total == 0 ? 0.0 : (member.checked / total).clamp(0.0, 1.0);
    final complete = total > 0 && member.checked >= total;
    final pending = member.pendingIn(widget.activities);
    final expandable = pending != null && total > 0;

    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: expandable ? () => setState(() => _open = !_open) : null,
          child: Semantics(
            button: expandable,
            expanded: expandable ? _open : null,
            label: '${member.name}, ${member.checked} dari $total selesai',
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  DaAvatar(name: member.name, picture: member.profilePicture),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                member.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: pSemiBold12.copyWith(color: style.text),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (complete) ...[
                              Icon(
                                LucideIcons.trophy,
                                size: 13,
                                color: style.gold,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              '${member.checked}/$total',
                              style: pBold12.copyWith(
                                color: complete ? style.accent : style.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(LucideIcons.star, size: 11, color: style.gold),
                            const SizedBox(width: 4),
                            Text(
                              '${member.xp} XP',
                              style: pRegular12.copyWith(color: style.muted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 6,
                            color: style.accent,
                            backgroundColor: style.line,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (expandable) ...[
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        LucideIcons.chevronDown,
                        size: 18,
                        color: style.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _open && pending != null
              ? _PendingList(pending: pending, dateLabel: widget.dateLabel)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _PendingList extends StatelessWidget {
  final List<DailyActivityItem> pending;
  final String dateLabel;
  const _PendingList({required this.pending, required this.dateLabel});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: style.field,
        borderRadius: BorderRadius.circular(14),
      ),
      child: pending.isEmpty
          ? Row(
              children: [
                Icon(LucideIcons.circleCheck, size: 16, color: style.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Semua ibadah $dateLabel sudah dilaksanakan.',
                    style: pSemiBold12.copyWith(color: style.accent),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum dilaksanakan $dateLabel (${pending.length})',
                  style: pBold12.copyWith(color: style.text),
                ),
                const SizedBox(height: 8),
                for (final item in pending)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          daVisual(item.icon).icon,
                          size: 15,
                          color: daVisual(item.icon).color,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.title,
                            style: pRegular12.copyWith(color: style.text),
                          ),
                        ),
                        if (item.xp > 0)
                          Text(
                            '+${item.xp} XP',
                            style: pRegular12.copyWith(color: style.muted),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    Widget block(double height, [double radius = 20]) => Container(
      height: height,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    return Shimmer.fromColors(
      baseColor: style.isDark
          ? const Color(0xFF222624)
          : const Color(0xFFE8EEEA),
      highlightColor: style.isDark
          ? const Color(0xFF303633)
          : const Color(0xFFF7FAF8),
      child: Column(
        children: [
          block(100, 24),
          block(170, 26),
          for (var i = 0; i < 4; i++) block(74),
        ],
      ),
    );
  }
}

// ─── sheets & dialogs ────────────────────────────────────────────────────────

void _showGroupActionsSheet(DailyActivityController controller) {
  Get.bottomSheet(
    DaSheet(
      title: 'Grup Aktivitas',
      subtitle: 'Saling menyemangati beribadah bersama.',
      children: [
        _SheetOption(
          icon: LucideIcons.usersRound,
          title: 'Buat grup baru',
          subtitle: 'Atur aktivitas bersama dan bagikan kode ke anggota.',
          onTap: () {
            Get.back();
            showTextInputDialog(
              title: 'Buat grup baru',
              hint: 'Nama grup, mis. Keluarga',
              confirmLabel: 'Buat',
              onSubmit: controller.createGroup,
            );
          },
        ),
        const SizedBox(height: 10),
        _SheetOption(
          icon: LucideIcons.logIn,
          title: 'Gabung dengan kode',
          subtitle: 'Masukkan kode dari pembuat grup.',
          onTap: () {
            Get.back();
            showTextInputDialog(
              title: 'Gabung dengan kode',
              hint: 'Kode grup, mis. AB12CD',
              confirmLabel: 'Gabung',
              capitalization: TextCapitalization.characters,
              maxLength: 12,
              onSubmit: controller.joinGroup,
            );
          },
        ),
      ],
    ),
    isScrollControlled: true,
  );
}

class _SheetOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _SheetOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Material(
      color: style.field,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: style.tint(style.accent),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, size: 21, color: style.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: pSemiBold14.copyWith(color: style.text)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: pRegular12.copyWith(color: style.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(LucideIcons.chevronRight, size: 18, color: style.muted),
            ],
          ),
        ),
      ),
    );
  }
}

void _showAddSheet(DailyActivityController controller) {
  Get.bottomSheet(_AddSheet(controller: controller), isScrollControlled: true);
}

class _AddSheet extends StatefulWidget {
  final DailyActivityController controller;
  const _AddSheet({required this.controller});

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _text = TextEditingController();
  final _xp = TextEditingController(text: '$_defaultXp');

  static const _defaultXp = 10;
  static const _maxXp = 1000;

  @override
  void dispose() {
    _text.dispose();
    _xp.dispose();
    super.dispose();
  }

  /// XP for the next activity; only sent for group lists.
  int get _xpValue => (int.tryParse(_xp.text) ?? _defaultXp).clamp(0, _maxXp);

  Future<void> _addCustom() async {
    final title = _text.text.trim();
    if (title.isEmpty || widget.controller.isSaving.value) return;
    if (await widget.controller.addActivity(title, xp: _xpValue)) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    final c = widget.controller;
    return DaSheet(
      title: 'Tambah Aktivitas',
      subtitle: 'Pilih saran di bawah atau tulis sendiri.',
      children: [
        if (c.groupId.value != null) ...[
          Row(
            children: [
              Icon(LucideIcons.star, size: 16, color: style.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'XP per aktivitas',
                  style: pBold14.copyWith(color: style.text),
                ),
              ),
              SizedBox(
                width: 96,
                child: TextField(
                  controller: _xp,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  cursorColor: style.accent,
                  style: pSemiBold14.copyWith(color: style.text),
                  decoration: style.input('10').copyWith(counterText: ''),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Setiap anggota mendapat XP ini saat mencentang aktivitas.',
            style: pRegular12.copyWith(color: style.muted),
          ),
          const SizedBox(height: 16),
        ],
        Obx(() {
          final saving = c.isSaving.value;
          final existing = (c.day.value?.activities ?? [])
              .map((a) => a.title.toLowerCase())
              .toSet();
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in c.presets)
                _presetChip(
                  style,
                  preset: p,
                  added: existing.contains(p.title.toLowerCase()),
                  onTap: saving
                      ? null
                      : () => c.addActivity(p.title, icon: p.key, xp: _xpValue),
                ),
            ],
          );
        }),
        const SizedBox(height: 22),
        Text('Aktivitas lainnya', style: pBold14.copyWith(color: style.text)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                maxLength: 100,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addCustom(),
                cursorColor: style.accent,
                style: pSemiBold14.copyWith(color: style.text),
                decoration: style.input('Tulis nama aktivitas…'),
              ),
            ),
            const SizedBox(width: 10),
            Obx(
              () => IconButton.filled(
                tooltip: 'Tambah',
                onPressed: c.isSaving.value ? null : _addCustom,
                style: IconButton.styleFrom(
                  backgroundColor: style.accent,
                  foregroundColor: style.onAccent,
                  disabledBackgroundColor: style.accent.withValues(alpha: 0.4),
                  fixedSize: const Size(50, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: c.isSaving.value
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: style.onAccent,
                        ),
                      )
                    : const Icon(LucideIcons.plus, size: 22),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _presetChip(
    DaStyle style, {
    required DailyActivityPreset preset,
    required bool added,
    required VoidCallback? onTap,
  }) {
    final visual = daVisual(preset.key);
    final color = added ? style.accent : visual.color;
    return Material(
      color: added ? style.tint(style.accent) : style.card,
      shape: StadiumBorder(
        side: BorderSide(color: added ? Colors.transparent : style.line),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: added ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 7, 14, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: style.tint(color),
                ),
                child: Icon(
                  added ? LucideIcons.check : visual.icon,
                  size: 14,
                  color: color,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  preset.title,
                  style: pSemiBold12.copyWith(
                    color: added ? style.accent : style.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showRenameDialog(
  DailyActivityController controller,
  DailyActivityItem item,
) {
  showTextInputDialog(
    title: 'Ubah nama',
    confirmLabel: 'Simpan',
    initialValue: item.title,
    onSubmit: (title) => controller.renameActivity(item, title),
  );
}

void _showXpDialog(DailyActivityController controller, DailyActivityItem item) {
  showTextInputDialog(
    title: 'Atur XP "${item.title}"',
    confirmLabel: 'Simpan',
    initialValue: '${item.xp}',
    hint: 'XP per centang, 0–1000',
    numeric: true,
    maxLength: 4,
    onSubmit: (value) => controller.setActivityXp(
      item,
      (int.tryParse(value) ?? 0).clamp(0, 1000),
    ),
  );
}

void _showDeleteDialog(
  DailyActivityController controller,
  DailyActivityItem item,
) {
  showDaConfirm(
    icon: LucideIcons.trash2,
    title: 'Hapus aktivitas?',
    message:
        '"${item.title}" dan seluruh riwayat centangnya akan dihapus'
        '${controller.groupId.value != null ? ' untuk semua anggota grup' : ''}.',
    confirmLabel: 'Hapus',
    onConfirm: () => controller.deleteActivity(item),
  );
}
