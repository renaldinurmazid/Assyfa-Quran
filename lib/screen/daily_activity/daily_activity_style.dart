/// Warna, ikon, dan komponen bersama untuk fitur Aktivitas Harian.
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/theme/app_color.dart';
import 'package:quran_app/theme/font.dart';

class DaStyle {
  final bool isDark;
  const DaStyle._(this.isDark);

  factory DaStyle.of(BuildContext context) =>
      DaStyle._(Theme.of(context).brightness == Brightness.dark);

  /// Hijau yang tetap terbaca sebagai teks/ikon di mode gelap.
  Color get accent => isDark ? const Color(0xFF4FCB8B) : AppColor.primaryColor;
  Color get onAccent => isDark ? const Color(0xFF05200F) : Colors.white;
  Color get gold => AppColor.secondaryColor;
  Color get danger =>
      isDark ? const Color(0xFFFF8078) : const Color(0xFFD64545);

  Color get background =>
      isDark ? AppColor.backgroundColorDark : const Color(0xFFF6F8F7);
  Color get card => isDark ? AppColor.surfaceColorDark : AppColor.surfaceColor;
  Color get text => isDark ? AppColor.textColorDark : const Color(0xFF15231B);
  Color get muted => isDark ? const Color(0xFF97A39D) : const Color(0xFF6C7A72);
  Color get line => isDark ? const Color(0xFF2C322F) : const Color(0xFFE7EDE9);
  Color get field => isDark ? const Color(0xFF262A28) : const Color(0xFFF1F5F3);

  List<Color> get heroColors => isDark
      ? const [Color(0xFF11603A), Color(0xFF0A3325)]
      : const [Color(0xFF26995B), Color(0xFF115C38)];

  List<BoxShadow> get shadow => isDark
      ? const []
      : [
          BoxShadow(
            color: const Color(0xFF0B3A29).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ];

  BoxDecoration box({double radius = 20}) => BoxDecoration(
    color: card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: line),
    boxShadow: shadow,
  );

  Color tint(Color color) => color.withValues(alpha: isDark ? 0.2 : 0.12);

  ButtonStyle get filledButton => FilledButton.styleFrom(
    backgroundColor: accent,
    foregroundColor: onAccent,
    disabledBackgroundColor: accent.withValues(alpha: 0.4),
    disabledForegroundColor: onAccent.withValues(alpha: 0.8),
    minimumSize: const Size(0, 48),
    padding: const EdgeInsets.symmetric(horizontal: 20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    textStyle: pBold14,
  );

  InputDecoration input(String? hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: 1.4),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: pRegular14.copyWith(color: muted),
      counterText: '',
      filled: true,
      fillColor: field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(Colors.transparent),
      enabledBorder: border(Colors.transparent),
      focusedBorder: border(accent),
    );
  }
}

/// Ikon dan warna tiap jenis ibadah.
({IconData icon, Color color}) daVisual(String? key) {
  return switch (key) {
    'sholat_berjamaah' => (
      icon: LucideIcons.users,
      color: const Color(0xFF1E9E5A),
    ),
    'tilawah' => (icon: LucideIcons.bookOpen, color: const Color(0xFF0E9AA7)),
    'sholat_malam' => (icon: LucideIcons.moon, color: const Color(0xFF6667DB)),
    'sholat_dhuha' => (icon: LucideIcons.sun, color: const Color(0xFFE0930A)),
    'sholat_rawatib' => (
      icon: LucideIcons.repeat,
      color: const Color(0xFF2F7FE0),
    ),
    'dzikir_pagi' => (
      icon: LucideIcons.sunrise,
      color: const Color(0xFFEC7A2F),
    ),
    'dzikir_petang' => (
      icon: LucideIcons.sunset,
      color: const Color(0xFF9B59C9),
    ),
    'murojaah' => (icon: LucideIcons.star, color: const Color(0xFFC9970F)),
    'puasa_sunnah' => (
      icon: LucideIcons.utensilsCrossed,
      color: const Color(0xFFB0764E),
    ),
    'sedekah' => (icon: LucideIcons.handHeart, color: const Color(0xFFDE5780)),
    _ => (icon: LucideIcons.listChecks, color: const Color(0xFF5F8A74)),
  };
}

const daShortDays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

const _longDays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// "Senin, 30 November"
String daLongDate(DateTime d) =>
    '${_longDays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

/// "30 November"
String daShortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

class DaBackButton extends StatelessWidget {
  const DaBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Center(
      child: IconButton(
        onPressed: () => Get.back(),
        style: IconButton.styleFrom(
          backgroundColor: style.card,
          side: BorderSide(color: style.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: Icon(LucideIcons.arrowLeft, size: 18, color: style.text),
      ),
    );
  }
}

/// Kartu gradasi hijau dengan hiasan lingkaran, dipakai sebagai header.
class DaHeroCard extends StatelessWidget {
  final Widget child;
  const DaHeroCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    Widget circle(double size, double alpha) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: style.heroColors,
        ),
        boxShadow: style.isDark
            ? null
            : [
                BoxShadow(
                  color: style.heroColors.last.withValues(alpha: 0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Stack(
        children: [
          Positioned(top: -46, right: -30, child: circle(150, 0.08)),
          Positioned(bottom: -60, left: -24, child: circle(130, 0.06)),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ],
      ),
    );
  }
}

class DaAvatar extends StatelessWidget {
  final String name;
  final String? picture;
  final double radius;
  const DaAvatar({
    super.key,
    required this.name,
    this.picture,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    final url = picture;
    final hasPicture = url != null && url.isNotEmpty;
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : trimmed.characters.first.toUpperCase();

    return CircleAvatar(
      radius: radius,
      backgroundColor: style.tint(style.accent),
      foregroundImage: hasPicture ? NetworkImage(url) : null,
      // Inisial tetap terlihat saat foto belum atau gagal dimuat.
      child: Text(initial, style: pBold14.copyWith(color: style.accent)),
    );
  }
}

/// Tampilan kosong / gagal / belum login.
class DaMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const DaMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: style.tint(style.accent),
            ),
            child: Icon(icon, size: 36, color: style.accent),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: pBold16.copyWith(color: style.text),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: pRegular12.copyWith(color: style.muted, height: 1.6),
          ),
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAction,
              style: style.filledButton,
              icon: Icon(actionIcon ?? LucideIcons.arrowRight, size: 18),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Isi bottom sheet: garis pegangan, judul, lalu konten. Aman saat keyboard muncul.
class DaSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  const DaSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    final media = MediaQuery.of(context);
    return Container(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      decoration: BoxDecoration(
        color: style.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: style.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(title, style: pBold18.copyWith(color: style.text)),
              const SizedBox(height: 4),
              Text(subtitle, style: pRegular12.copyWith(color: style.muted)),
              const SizedBox(height: 18),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog konfirmasi untuk tindakan yang menghapus / mengeluarkan.
void showDaConfirm({
  required IconData icon,
  required String title,
  required String message,
  required String confirmLabel,
  required VoidCallback onConfirm,
}) {
  Get.dialog(
    Builder(
      builder: (context) {
        final style = DaStyle.of(context);
        return Dialog(
          backgroundColor: style.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: style.tint(style.danger),
                  ),
                  child: Icon(icon, size: 28, color: style.danger),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: pBold18.copyWith(color: style.text),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: pRegular12.copyWith(color: style.muted, height: 1.6),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: DaCancelButton(onPressed: () => Get.back()),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Get.back();
                          onConfirm();
                        },
                        style: style.filledButton.copyWith(
                          backgroundColor: WidgetStatePropertyAll(style.danger),
                          foregroundColor: WidgetStatePropertyAll(
                            style.isDark ? Colors.black : Colors.white,
                          ),
                        ),
                        child: Text(confirmLabel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class DaCancelButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const DaCancelButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final style = DaStyle.of(context);
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: style.muted,
        side: BorderSide(color: style.line),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: pSemiBold14,
      ),
      child: const Text('Batal'),
    );
  }
}

/// Item menu titik tiga dengan ikon.
PopupMenuItem<String> daMenuItem(
  String value,
  IconData icon,
  String label, {
  Color? color,
}) {
  return PopupMenuItem(
    value: value,
    child: Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 12),
        Text(label, style: pSemiBold12.copyWith(color: color)),
      ],
    ),
  );
}
