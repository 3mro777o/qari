import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../themes.dart';

/// Shared page title header with optional item count badge and trailing action.
class QariPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final QariPalette palette;
  final Widget? trailing;

  const QariPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    required this.palette,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    height: 1.15,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: palette.subtext,
                      fontSize: 13,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Clean sentence-case section header (avoids generic all-caps eyebrows).
class QariSectionHeader extends StatelessWidget {
  final String title;
  final QariPalette palette;
  final String? count;
  final Widget? trailing;

  const QariSectionHeader({
    super.key,
    required this.title,
    required this.palette,
    this.count,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              count!,
              style: TextStyle(
                color: palette.subtext,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

/// Octagram (Rub el Hizb inspired) geometric badge for Surah numbers.
class SurahNumberBadge extends StatelessWidget {
  final int number;
  final QariPalette palette;
  final bool active;
  final double size;

  const SurahNumberBadge({
    super.key,
    required this.number,
    required this.palette,
    this.active = false,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OctagramPainter(
          strokeColor: active
              ? palette.accent
              : palette.border.withValues(alpha: 0.65),
          fillColor: active ? palette.accentSoft : palette.surfaceAlt.withValues(alpha: 0.55),
          strokeWidth: active ? 1.4 : 1.0,
        ),
        child: Center(
          child: Text(
            '$number',
            style: TextStyle(
              color: active ? palette.accent : palette.text,
              fontSize: size * 0.31,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _OctagramPainter extends CustomPainter {
  final Color strokeColor;
  final Color fillColor;
  final double strokeWidth;

  const _OctagramPainter({
    required this.strokeColor,
    required this.fillColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.36;
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final rect = Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(3));

    for (final angle in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      canvas.drawRRect(rrect, fillPaint);
      canvas.drawRRect(rrect, strokePaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _OctagramPainter old) =>
      old.strokeColor != strokeColor ||
      old.fillColor != fillColor ||
      old.strokeWidth != strokeWidth;
}

/// Monogram avatar for Qaris with subtle palette-tinted gradient.
class QariAvatar extends StatelessWidget {
  final String name;
  final QariPalette palette;
  final double size;
  final bool highlight;

  const QariAvatar({
    super.key,
    required this.name,
    required this.palette,
    this.size = 44,
    this.highlight = false,
  });

  String _initials() {
    final cleaned = name.replaceAll(RegExp(r'[^A-Za-z\u0600-\u06FF\s]'), ' ').trim();
    final parts = cleaned.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return 'Q';
    if (parts.length == 1) {
      return parts.first.substring(0, math.min(2, parts.first.length)).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hash = name.codeUnits.fold<int>(0, (a, b) => a + b);
    final useAlt = hash.isOdd;
    final tint = highlight ? palette.accent : (useAlt ? palette.accent2 : palette.accent);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tint.withValues(alpha: 0.24),
            palette.surfaceAlt,
          ],
        ),
        border: Border.all(
          color: tint.withValues(alpha: highlight ? 0.65 : 0.28),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(),
        style: TextStyle(
          color: tint,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Subtle architectural Mihrab arch artwork for the full player.
class MihrabArtwork extends StatelessWidget {
  final QariPalette palette;
  final String centerPrimary;
  final String? centerSecondary;
  final bool isLive;

  const MihrabArtwork({
    super.key,
    required this.palette,
    required this.centerPrimary,
    this.centerSecondary,
    this.isLive = false,
  });

  @override
  Widget build(BuildContext context) {
    final glowColor = isLive ? palette.live : palette.accent;
    return Center(
      child: Container(
        width: 236,
        height: 236,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(36),
          gradient: RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 0.95,
            colors: [
              glowColor.withValues(alpha: 0.18),
              palette.surface,
              palette.bg,
            ],
          ),
          border: Border.all(
            color: glowColor.withValues(alpha: 0.28),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: glowColor.withValues(alpha: 0.14),
              blurRadius: 36,
              spreadRadius: 2,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: CustomPaint(
          painter: _MihrabArchPainter(
            lineColor: glowColor.withValues(alpha: 0.35),
            accentColor: palette.accent2.withValues(alpha: 0.22),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLive) ...[
                  Icon(Icons.radio_rounded, color: palette.live, size: 44),
                  const SizedBox(height: 12),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: palette.live,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.2,
                    ),
                  ),
                ] else ...[
                  Text(
                    centerPrimary,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  if (centerSecondary != null && centerSecondary!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.borderSubtle),
                      ),
                      child: Text(
                        centerSecondary!,
                        style: TextStyle(
                          color: palette.subtext,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MihrabArchPainter extends CustomPainter {
  final Color lineColor;
  final Color accentColor;

  const _MihrabArchPainter({required this.lineColor, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final innerPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    Path buildArch(double inset) {
      final left = inset;
      final right = size.width - inset;
      final bottom = size.height - inset;
      final top = inset;
      final midX = size.width / 2;
      final shoulderY = size.height * 0.42;

      return Path()
        ..moveTo(left, bottom)
        ..lineTo(left, shoulderY)
        ..quadraticBezierTo(left, top + (shoulderY - top) * 0.35, midX, top)
        ..quadraticBezierTo(right, top + (shoulderY - top) * 0.35, right, shoulderY)
        ..lineTo(right, bottom)
        ..close();
    }

    canvas.drawPath(buildArch(16), paint);
    canvas.drawPath(buildArch(24), innerPaint);
  }

  @override
  bool shouldRepaint(covariant _MihrabArchPainter old) =>
      old.lineColor != lineColor || old.accentColor != accentColor;
}

/// Guided empty state with subtle glow icon and optional CTA.
class QariEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final QariPalette palette;
  final String? actionLabel;
  final VoidCallback? onAction;

  const QariEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.palette,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.accentSoft,
                border: Border.all(color: palette.accent.withValues(alpha: 0.28)),
              ),
              child: Icon(icon, color: palette.accent, size: 30),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.text,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.subtext,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Unified grouped surface container with hairline borders.
class QariSurfaceGroup extends StatelessWidget {
  final QariPalette palette;
  final List<Widget> children;
  final EdgeInsetsGeometry? margin;

  const QariSurfaceGroup({
    super.key,
    required this.palette,
    required this.children,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 0.7,
                  indent: 16,
                  endIndent: 16,
                  color: palette.borderSubtle,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Consistent pill tag for metadata (Meccan/Medinan, Offline, Live).
class QariTag extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const QariTag({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean search field with built-in clear button.
class QariSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final VoidCallback onChanged;

  const QariSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    this.icon = Icons.search_rounded,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
              )
            : null,
      ),
    );
  }
}
