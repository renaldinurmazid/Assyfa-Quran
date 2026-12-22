import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/theme/app_color.dart';
import 'package:quran_app/theme/font.dart';

/// Arabic text of the Arabic course. The "Traditional Arabic" family must be declared under `fonts:`
/// in pubspec.yaml (its .ttf files are not in the repo); without it Flutter uses the system font.
const arabicFontFamily = 'Traditional Arabic';

TextStyle arabicTextStyle({
  double size = 28,
  Color? color,
  FontWeight weight = FontWeight.w600,
}) {
  return TextStyle(
    fontFamily: arabicFontFamily,
    fontSize: size,
    fontWeight: weight,
    height: 1.9,
    color: color,
  );
}

bool arabicContains(String text) => RegExp(r'[؀-ۿ]').hasMatch(text);

// ─── Palette ────────────────────────────────────────────────────────────────

/// Colours of the Arabic course, built on the app theme for light and dark.
/// The `*Shade` colours are the hard bottom edge of the raised ("3D") surfaces.
class ArabicPalette {
  final bool dark;
  const ArabicPalette(this.dark);

  static ArabicPalette of(BuildContext context) =>
      ArabicPalette(context.isDarkMode);

  Color _pick(int light, int night) => Color(dark ? night : light);

  /// Fill behind white text; use [primaryText] for green text on a surface.
  Color get primary => dark ? AppColor.primaryColorDark : AppColor.primaryColor;
  Color get primaryShade => _pick(0xFF135631, 0xFF003D1E);
  Color get primaryText => _pick(0xFF1D7946, 0xFF6FCF97);
  Color get primaryTint => _pick(0xFFE6F3EB, 0xFF16291F);

  Color get amber => AppColor.secondaryColor;
  Color get amberShade => _pick(0xFFC98A05, 0xFFA97404);
  Color get amberText => _pick(0xFF9A6A00, 0xFFFFC94D);
  Color get amberTint => _pick(0xFFFEF3D9, 0xFF2E2615);

  Color get success => const Color(0xFF2E9E5B);
  Color get successShade => const Color(0xFF1F7A44);
  Color get successText => _pick(0xFF1F7A44, 0xFF7DDBA3);
  Color get successTint => _pick(0xFFE3F5E9, 0xFF14301F);

  Color get danger => const Color(0xFFD64545);
  Color get dangerShade => const Color(0xFFA83232);
  Color get dangerText => _pick(0xFFA83232, 0xFFFF9B9B);
  Color get dangerTint => _pick(0xFFFCE8E8, 0xFF391C1C);

  Color get card => _pick(0xFFFFFFFF, 0xFF1E1E1E);
  Color get line => _pick(0xFFE4E8E5, 0xFF333333);
  Color get ink => _pick(0xFF26302B, 0xFFE5E5E5);
  Color get muted => _pick(0xFF6E7872, 0xFF9AA39E);
  Color get mint => _pick(0xFFEEF6F3, 0xFF18261F);

  Color get disabled => _pick(0xFFE3E8E5, 0xFF2A2D2B);
  Color get disabledShade => _pick(0xFFC7CFCA, 0xFF1D1F1E);
  Color get disabledText => _pick(0xFF7E8882, 0xFF7C847F);
}

// ─── Nuna ───────────────────────────────────────────────────────────────────

/// The course mascot, a living letter nun (ن).
enum NunaPose {
  /// Greeting and material.
  senang,

  /// Right answers and finished lessons.
  gembira,

  /// Wrong answers and retries.
  semangat,

  /// Questions that need some thought.
  berpikir,

  /// Locked or empty content.
  tidur;

  /// Still picture, used while the animation loads and when motion is off.
  String get asset => 'assets/images/svg/nuna-$name.svg';

  /// Looping Lottie version of [asset].
  String get animation => 'assets/lottie/nuna/nuna-$name.json';
}

/// Nuna, animated unless the system asks for reduced motion. It takes the same
/// room as the still picture; jumps and waves may paint slightly outside it.
class NunaView extends StatelessWidget {
  final NunaPose pose;
  final double width;
  const NunaView(this.pose, {super.key, this.width = 96});

  /// Size of the drawing, and of the margin the animations add on every side.
  static const _art = Size(860, 830);
  static const _margin = 130.0;

  @override
  Widget build(BuildContext context) {
    final scale = width / _art.width;
    final height = _art.height * scale;
    final still = SvgPicture.asset(pose.asset, width: width, height: height);

    return Semantics(
      label: 'Nuna',
      image: true,
      child: MediaQuery.disableAnimationsOf(context)
          ? still
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: width,
                height: height,
                child: OverflowBox(
                  maxWidth: width + 2 * _margin * scale,
                  maxHeight: height + 2 * _margin * scale,
                  child: RepaintBoundary(
                    child: Lottie.asset(
                      pose.animation,
                      width: width + 2 * _margin * scale,
                      height: height + 2 * _margin * scale,
                      frameBuilder: (_, child, composition) =>
                          composition == null ? Center(child: still) : child,
                      errorBuilder: (_, _, _) => Center(child: still),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Speech bubble with the raised card look.
class ArabicBubble extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const ArabicBubble({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line, width: 2),
      ),
      child: child,
    );
  }
}

class NunaSays extends StatelessWidget {
  final NunaPose pose;
  final String text;
  final double nunaWidth;
  const NunaSays({
    super.key,
    required this.pose,
    required this.text,
    this.nunaWidth = 88,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return Row(
      children: [
        NunaView(pose, width: nunaWidth),
        const SizedBox(width: 8),
        Flexible(
          child: ArabicBubble(
            child: Text(text, style: pSemiBold12.copyWith(color: p.ink)),
          ),
        ),
      ],
    );
  }
}

// ─── Buttons ────────────────────────────────────────────────────────────────

enum ArabicButtonStyle { primary, amber, success, danger, outline, light }

/// Chunky button that sinks into its bottom edge while pressed.
class ArabicButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final ArabicButtonStyle style;
  final IconData? icon;
  final bool busy;
  final double height;

  const ArabicButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = ArabicButtonStyle.primary,
    this.icon,
    this.busy = false,
    this.height = 52,
  });

  @override
  State<ArabicButton> createState() => _ArabicButtonState();
}

class _ArabicButtonState extends State<ArabicButton> {
  bool _down = false;

  void _press(bool value) {
    if (mounted && widget.onPressed != null) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    var (fill, shade, text) = switch (widget.style) {
      ArabicButtonStyle.primary => (p.primary, p.primaryShade, Colors.white),
      ArabicButtonStyle.amber => (p.amber, p.amberShade, Colors.white),
      ArabicButtonStyle.success => (p.success, p.successShade, Colors.white),
      ArabicButtonStyle.danger => (p.danger, p.dangerShade, Colors.white),
      ArabicButtonStyle.outline => (p.card, p.line, p.primaryText),
      // White on the green celebration screen, in both themes.
      ArabicButtonStyle.light => (
        Colors.white,
        const Color(0xFFB9D8C6),
        AppColor.primaryColor,
      ),
    };
    final enabled = widget.onPressed != null && !widget.busy;
    if (!enabled && !widget.busy) {
      (fill, shade, text) = (p.disabled, p.disabledShade, p.disabledText);
    }
    final down = _down && enabled;

    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          width: double.infinity,
          constraints: BoxConstraints(minHeight: widget.height),
          margin: EdgeInsets.only(top: down ? 4 : 0, bottom: down ? 0 : 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
            border: widget.style == ArabicButtonStyle.outline
                ? Border.all(color: p.line, width: 2)
                : null,
            boxShadow: [
              BoxShadow(color: shade, offset: Offset(0, down ? 0 : 4)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.busy)
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: text),
                )
              else ...[
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 18, color: text),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    style: pBold14.copyWith(color: text),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Plain text action placed under a main [ArabicButton].
class ArabicTextAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const ArabicTextAction({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Text(
        label,
        style: pBold14.copyWith(
          color: color ?? ArabicPalette.of(context).muted,
        ),
      ),
    );
  }
}

class ArabicCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final Color? background;
  final Color? color;

  const ArabicCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.background,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: background ?? p.card,
        shape: CircleBorder(
          side: background == null
              ? BorderSide(color: p.line, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: 40,
            child: Icon(icon, size: 20, color: color ?? p.ink),
          ),
        ),
      ),
    );
  }
}

AppBar arabicAppBar(BuildContext context, String title) {
  final scheme = context.theme.colorScheme;
  return AppBar(
    backgroundColor: scheme.surface,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    leading: Center(
      child: ArabicCircleButton(
        icon: LucideIcons.arrowLeft,
        tooltip: 'Kembali',
        onTap: () => Get.back(),
      ),
    ),
    title: Text(title, style: pBold16),
    actions: const [SizedBox(width: 56)],
  );
}

// ─── Surfaces ───────────────────────────────────────────────────────────────

/// Raised card: coloured border with a hard bottom edge.
BoxDecoration arabicCardDecoration(
  BuildContext context, {
  Color? border,
  Color? fill,
  double radius = 20,
  double lift = 0,
}) {
  final p = ArabicPalette.of(context);
  return BoxDecoration(
    color: fill ?? p.card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border ?? p.line, width: 2),
    boxShadow: lift == 0
        ? null
        : [BoxShadow(color: border ?? p.line, offset: Offset(0, lift))],
  );
}

/// Rounded progress bar with a highlight stripe on the filled part.
class ArabicProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color? color;
  final Color? track;

  const ArabicProgressBar({
    super.key,
    required this.value,
    this.height = 12,
    this.color,
    this.track,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: track ?? p.disabled,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color ?? p.primary,
                borderRadius: BorderRadius.circular(height),
              ),
              child: Align(
                alignment: const Alignment(0, -0.4),
                child: Container(
                  height: height * 0.22,
                  margin: EdgeInsets.symmetric(horizontal: height * 0.6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet shown when a locked level or lesson is tapped.
Future<void> showArabicLockedSheet(
  BuildContext context, {
  required String message,
}) {
  final p = ArabicPalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: p.card,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          children: [
            const NunaView(NunaPose.tidur, width: 160),
            const SizedBox(height: 12),
            Text('Masih terkunci', style: pBold20),
            const SizedBox(height: 6),
            Text(
              message,
              style: pMedium12.copyWith(color: p.muted, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            ArabicButton(
              label: 'MENGERTI',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Full-height empty or error state with Nuna. Works inside a [RefreshIndicator].
class ArabicEmptyState extends StatelessWidget {
  final NunaPose pose;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  const ArabicEmptyState({
    super.key,
    this.pose = NunaPose.tidur,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.hasBoundedHeight
                ? (constraints.maxHeight - 64).clamp(0, double.infinity)
                : 0,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              NunaView(pose, width: 150),
              const SizedBox(height: 16),
              Text(title, style: pBold16, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: pMedium12.copyWith(color: p.muted),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: 180,
                  child: ArabicButton(label: 'COBA LAGI', onPressed: onRetry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Media ──────────────────────────────────────────────────────────────────

/// Rounded network image that disappears quietly when it fails to load.
class ArabicImage extends StatelessWidget {
  final String url;
  final double? height;
  final BoxFit fit;
  final double radius;

  const ArabicImage({
    super.key,
    required this.url,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedNetworkImage(
        imageUrl: url,
        height: height,
        width: double.infinity,
        fit: fit,
        placeholder: (_, __) => Container(
          height: height ?? 120,
          color: context.theme.colorScheme.surfaceContainerHighest,
        ),
        errorWidget: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Plays one audio URL; tapping again stops it.
class ArabicAudioButton extends StatefulWidget {
  final String url;
  final double size;

  const ArabicAudioButton({super.key, required this.url, this.size = 56});

  @override
  State<ArabicAudioButton> createState() => _ArabicAudioButtonState();
}

class _ArabicAudioButtonState extends State<ArabicAudioButton> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _sub;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _sub = _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playing = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.stop();
      } else {
        await _player.play(UrlSource(widget.url));
      }
    } catch (_) {
      // An unreachable file simply does not play.
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final size = widget.size;
    return Semantics(
      button: true,
      label: _playing ? 'Hentikan suara' : 'Putar suara',
      child: GestureDetector(
        onTap: _toggle,
        child: Container(
          width: size,
          height: size,
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: p.primary,
            borderRadius: BorderRadius.circular(size * 0.3),
            boxShadow: [
              BoxShadow(color: p.primaryShade, offset: const Offset(0, 4)),
            ],
          ),
          child: Icon(
            _playing ? LucideIcons.square : LucideIcons.volume2,
            color: Colors.white,
            size: size * 0.48,
          ),
        ),
      ),
    );
  }
}

// ─── Small pieces ───────────────────────────────────────────────────────────

/// Small rounded label used for kinds, durations and XP.
class ArabicChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final Color? background;

  const ArabicChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: pBold10.copyWith(color: color),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class ArabicShimmerBox extends StatelessWidget {
  final double height;
  const ArabicShimmerBox({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: context.theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.6,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }
}

/// Fade + slide-up on first build; [delay] staggers siblings.
class ArabicReveal extends StatelessWidget {
  final Widget child;
  final int delay;
  const ArabicReveal({super.key, required this.child, this.delay = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + delay * 120),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 18),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
