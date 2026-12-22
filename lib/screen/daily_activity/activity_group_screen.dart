import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/models/daily_activity/activity_group_model.dart';
import 'package:quran_app/screen/daily_activity/activity_group_controller.dart';
import 'package:quran_app/screen/daily_activity/daily_activity_style.dart';
import 'package:quran_app/screen/daily_activity/text_input_dialog.dart';
import 'package:quran_app/theme/font.dart';

class ActivityGroupScreen extends StatelessWidget {
  const ActivityGroupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (Get.isRegistered<ActivityGroupController>()) {
      Get.delete<ActivityGroupController>();
    }
    // Jangan membaca Theme/MediaQuery di sini: rebuild akan membuat ulang controller.
    final controller = Get.put(ActivityGroupController());
    return _ActivityGroupView(controller: controller);
  }
}

class _ActivityGroupView extends StatelessWidget {
  final ActivityGroupController controller;
  const _ActivityGroupView({required this.controller});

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
        title: Text(
          'Grup Aktivitas',
          style: pBold18.copyWith(color: style.text),
        ),
        actions: [
          Obx(() {
            if (controller.detail.value?.group.isOwner != true) {
              return const SizedBox.shrink();
            }
            return PopupMenuButton<String>(
              tooltip: 'Opsi grup',
              icon: Icon(
                LucideIcons.ellipsisVertical,
                size: 20,
                color: style.text,
              ),
              color: style.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onSelected: (v) {
                if (v == 'rename') _renameDialog(controller);
                if (v == 'delete') _deleteDialog(controller);
              },
              itemBuilder: (_) => [
                daMenuItem('rename', LucideIcons.pencil, 'Ubah nama grup'),
                daMenuItem(
                  'delete',
                  LucideIcons.trash2,
                  'Hapus grup',
                  color: style.danger,
                ),
              ],
            );
          }),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          final detail = controller.detail.value;
          if (detail == null) {
            if (controller.isLoading.value) {
              return Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: style.accent,
                ),
              );
            }
            return Center(
              child: SingleChildScrollView(
                child: DaMessage(
                  icon: LucideIcons.wifiOff,
                  title: 'Gagal memuat grup',
                  message: 'Periksa koneksi internet, lalu coba lagi.',
                  actionLabel: 'Coba lagi',
                  actionIcon: LucideIcons.refreshCw,
                  onAction: controller.load,
                ),
              ),
            );
          }
          return RefreshIndicator(
            color: style.accent,
            onRefresh: controller.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                _CodeCard(
                  controller: controller,
                  group: detail.group,
                  memberCount: detail.members.length,
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.info, size: 15, color: style.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Anggota baru bergabung lewat Aktivitas Harian → Buat / gabung grup.',
                        style: pRegular12.copyWith(
                          color: style.muted,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
                if (detail.group.isOwner) ...[
                  const SizedBox(height: 16),
                  _ReminderCard(
                    controller: controller,
                    enabled: detail.group.reminderEnabled,
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Anggota',
                        style: pBold16.copyWith(color: style.text),
                      ),
                    ),
                    if (detail.group.isOwner)
                      Obx(
                        () => TextButton.icon(
                          onPressed: controller.isExporting.value
                              ? null
                              : () => _exportSheet(controller),
                          icon: controller.isExporting.value
                              ? SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: style.accent,
                                  ),
                                )
                              : const Icon(
                                  LucideIcons.fileSpreadsheet,
                                  size: 16,
                                ),
                          label: const Text('Ekspor Excel'),
                          style: TextButton.styleFrom(
                            foregroundColor: style.accent,
                            textStyle: pSemiBold12,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: style.box(),
                  child: Column(
                    children: [
                      for (final (i, m) in detail.members.indexed) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            indent: 16,
                            endIndent: 16,
                            color: style.line,
                          ),
                        _MemberTile(
                          controller: controller,
                          member: m,
                          canRemove: detail.group.isOwner && !m.isOwner,
                        ),
                      ],
                    ],
                  ),
                ),
                if (!detail.group.isOwner) ...[
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => _leaveDialog(controller),
                    icon: const Icon(LucideIcons.logOut, size: 18),
                    label: const Text('Keluar dari grup'),
                    style: style.filledButton.copyWith(
                      backgroundColor: WidgetStatePropertyAll(
                        style.tint(style.danger),
                      ),
                      foregroundColor: WidgetStatePropertyAll(style.danger),
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _CodeCard extends StatelessWidget {
  final ActivityGroupController controller;
  final ActivityGroup group;
  final int memberCount;
  const _CodeCard({
    required this.controller,
    required this.group,
    required this.memberCount,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    final faded = Colors.white.withValues(alpha: 0.75);

    return DaHeroCard(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.16),
            ),
            child: const Icon(
              LucideIcons.usersRound,
              size: 28,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            group.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: pBold20.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            '$memberCount anggota',
            style: pRegular12.copyWith(color: faded),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: Column(
              children: [
                Text('Kode grup', style: pRegular12.copyWith(color: faded)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SelectableText(
                    group.code,
                    maxLines: 1,
                    style: pBold24.copyWith(
                      fontSize: 30,
                      letterSpacing: 6,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: controller.copyCode,
                  icon: const Icon(LucideIcons.copy, size: 16),
                  label: const Text('Salin'),
                  style: style.filledButton.copyWith(
                    backgroundColor: WidgetStatePropertyAll(
                      Colors.white.withValues(alpha: 0.18),
                    ),
                    foregroundColor: const WidgetStatePropertyAll(Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: controller.shareCode,
                  icon: const Icon(LucideIcons.share2, size: 16),
                  label: const Text('Bagikan'),
                  style: style.filledButton.copyWith(
                    backgroundColor: const WidgetStatePropertyAll(Colors.white),
                    foregroundColor: WidgetStatePropertyAll(
                      style.heroColors.last,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Owner-only switch: remind members who still have unfinished items every evening at 20.45.
class _ReminderCard extends StatelessWidget {
  final ActivityGroupController controller;
  final bool enabled;
  const _ReminderCard({required this.controller, required this.enabled});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: style.box(),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: style.tint(style.gold),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(LucideIcons.bellRing, size: 20, color: style.gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengingat harian',
                  style: pSemiBold14.copyWith(color: style.text),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kirim notifikasi pukul 20.45 ke anggota yang belum menyelesaikan ibadah hari ini.',
                  style: pRegular12.copyWith(color: style.muted, height: 1.4),
                ),
              ],
            ),
          ),
          Obx(
            () => Switch.adaptive(
              value: enabled,
              activeThumbColor: style.accent,
              onChanged: controller.isSaving.value
                  ? null
                  : controller.setReminder,
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final ActivityGroupController controller;
  final ActivityGroupMember member;
  final bool canRemove;
  const _MemberTile({
    required this.controller,
    required this.member,
    required this.canRemove,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, canRemove ? 8 : 16, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            DaAvatar(name: member.name, picture: member.profilePicture),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                member.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: pSemiBold14.copyWith(color: style.text),
              ),
            ),
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: style.tint(style.accent),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.star, size: 12, color: style.gold),
                  const SizedBox(width: 5),
                  Text(
                    '${member.xp} XP',
                    style: pSemiBold12.copyWith(color: style.text),
                  ),
                ],
              ),
            ),
            if (member.isOwner)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: style.tint(style.gold),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.crown, size: 13, color: style.gold),
                    const SizedBox(width: 5),
                    Text(
                      'Pembuat',
                      style: pSemiBold12.copyWith(color: style.text),
                    ),
                  ],
                ),
              ),
            if (canRemove)
              IconButton(
                tooltip: 'Keluarkan',
                onPressed: () => _removeDialog(controller, member),
                icon: const Icon(LucideIcons.userMinus, size: 18),
                color: style.danger,
              ),
          ],
        ),
      ),
    );
  }
}

// ─── export ──────────────────────────────────────────────────────────────────

void _exportSheet(ActivityGroupController controller) {
  Get.bottomSheet(
    DaSheet(
      title: 'Ekspor XP ke Excel',
      subtitle: 'Rekap XP dan centang setiap anggota dalam satu file .xlsx.',
      children: [
        _ExportOption(
          icon: LucideIcons.calendarDays,
          title: 'Mingguan',
          subtitle: 'Minggu ini, Senin sampai Minggu.',
          onTap: () {
            Get.back();
            controller.exportXp('weekly');
          },
        ),
        const SizedBox(height: 10),
        _ExportOption(
          icon: LucideIcons.calendarRange,
          title: 'Bulanan',
          subtitle: 'Bulan ini, tanggal 1 sampai akhir bulan.',
          onTap: () {
            Get.back();
            controller.exportXp('monthly');
          },
        ),
      ],
    ),
    isScrollControlled: true,
  );
}

class _ExportOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _ExportOption({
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
              Icon(LucideIcons.download, size: 18, color: style.muted),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── dialogs ─────────────────────────────────────────────────────────────────

void _renameDialog(ActivityGroupController controller) {
  showTextInputDialog(
    title: 'Ubah nama grup',
    confirmLabel: 'Simpan',
    initialValue: controller.detail.value?.group.name,
    onSubmit: controller.rename,
  );
}

void _deleteDialog(ActivityGroupController controller) {
  showDaConfirm(
    icon: LucideIcons.trash2,
    title: 'Hapus grup?',
    message:
        'Grup, daftar aktivitasnya, dan seluruh riwayat centang anggota akan '
        'dihapus untuk semua orang. Tindakan ini tidak bisa dibatalkan.',
    confirmLabel: 'Hapus',
    onConfirm: controller.deleteGroup,
  );
}

void _leaveDialog(ActivityGroupController controller) {
  showDaConfirm(
    icon: LucideIcons.logOut,
    title: 'Keluar dari grup?',
    message: 'Anda bisa bergabung lagi nanti dengan kode grup yang sama.',
    confirmLabel: 'Keluar',
    onConfirm: controller.leaveGroup,
  );
}

void _removeDialog(
  ActivityGroupController controller,
  ActivityGroupMember member,
) {
  showDaConfirm(
    icon: LucideIcons.userMinus,
    title: 'Keluarkan anggota?',
    message: '${member.name} tidak akan lagi melihat grup ini.',
    confirmLabel: 'Keluarkan',
    onConfirm: () => controller.removeMember(member),
  );
}
