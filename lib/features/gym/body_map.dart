import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../theme.dart';

/// A small schematic body, front and back, with the worked muscles filled in.
/// Drawn here as vector shapes, so no third-party art is involved.
class BodyMap extends StatelessWidget {
  const BodyMap({super.key, required this.primary, required this.secondary});

  /// Zone keys the painter understands: chest, abs, shoulders, biceps,
  /// triceps, back, glutes, legs, calves.
  final Set<String> primary;
  final Set<String> secondary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _figure(scheme, front: true, label: S.t('bodyFront'))),
        const SizedBox(width: Gap.m),
        Expanded(child: _figure(scheme, front: false, label: S.t('bodyBack'))),
      ],
    );
  }

  Widget _figure(
    ColorScheme scheme, {
    required bool front,
    required String label,
  }) {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 0.38,
          child: CustomPaint(
            painter: _BodyPainter(
              outline: scheme.outlineVariant,
              skin: scheme.surfaceContainerHighest,
              primaryColor: scheme.primary,
              secondaryColor: scheme.primary.withValues(alpha: 0.30),
              front: front,
              primary: primary,
              secondary: secondary,
            ),
          ),
        ),
        const SizedBox(height: Gap.xs),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter({
    required this.outline,
    required this.skin,
    required this.primaryColor,
    required this.secondaryColor,
    required this.front,
    required this.primary,
    required this.secondary,
  });

  final Color outline;
  final Color skin;
  final Color primaryColor;
  final Color secondaryColor;
  final bool front;
  final Set<String> primary;
  final Set<String> secondary;

  Color? _fill(String key) {
    if (primary.contains(key)) return primaryColor;
    if (secondary.contains(key)) return secondaryColor;
    return null;
  }

  /// A tapered limb from [top] wide to [bottom] wide between [y0] and [y1].
  Path _limb(double cx, double top, double bottom, double y0, double y1) {
    final path = Path();
    final mid = (y0 + y1) / 2;
    path.moveTo(cx - top / 2, y0);
    path.quadraticBezierTo(cx - top / 2, mid, cx - bottom / 2, y1);
    path.quadraticBezierTo(cx, y1 + (y1 - y0) * 0.04, cx + bottom / 2, y1);
    path.quadraticBezierTo(cx + top / 2, mid, cx + top / 2, y0);
    path.quadraticBezierTo(cx, y0 - (y1 - y0) * 0.02, cx - top / 2, y0);
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final skinPaint = Paint()..color = skin;
    final outlinePaint = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final cx = w / 2;

    // Torso outline: wide shoulders, narrow waist, slightly wider hips.
    final torso = Path()
      ..moveTo(cx - w * 0.26, h * 0.145)
      ..quadraticBezierTo(cx, h * 0.115, cx + w * 0.26, h * 0.145)
      ..quadraticBezierTo(cx + w * 0.20, h * 0.28, cx + w * 0.155, h * 0.40)
      ..quadraticBezierTo(cx + w * 0.185, h * 0.47, cx + w * 0.185, h * 0.53)
      ..quadraticBezierTo(cx, h * 0.565, cx - w * 0.185, h * 0.53)
      ..quadraticBezierTo(cx - w * 0.185, h * 0.47, cx - w * 0.155, h * 0.40)
      ..quadraticBezierTo(cx - w * 0.20, h * 0.28, cx - w * 0.26, h * 0.145)
      ..close();

    // Head and neck.
    final head = Rect.fromCenter(
      center: Offset(cx, h * 0.055),
      width: w * 0.22,
      height: h * 0.09,
    );
    canvas.drawOval(head, skinPaint);
    canvas.drawOval(head, outlinePaint);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, h * 0.115),
        width: w * 0.10,
        height: h * 0.05,
      ),
      skinPaint,
    );

    canvas.drawPath(torso, skinPaint);

    // Muscle zones inside the torso, clipped so the outline stays smooth.
    canvas.save();
    canvas.clipPath(torso);
    void band(String key, double y0, double y1, {double inset = 0.02}) {
      final fill = _fill(key);
      if (fill == null) return;
      canvas.drawRect(
        Rect.fromLTRB(
          cx - w * (0.5 - inset),
          h * y0,
          cx + w * (0.5 - inset),
          h * y1,
        ),
        Paint()..color = fill,
      );
    }

    if (front) {
      band('chest', 0.13, 0.27);
      band('abs', 0.29, 0.43);
      band('glutes', 0.47, 0.56);
    } else {
      band('back', 0.13, 0.40);
      band('glutes', 0.44, 0.56);
    }
    canvas.restore();
    canvas.drawPath(torso, outlinePaint);

    // Shoulders sit at the top corners of the torso.
    for (final side in [-1, 1]) {
      final path = _limb(
        cx + side * w * 0.275,
        w * 0.15,
        w * 0.13,
        h * 0.135,
        h * 0.20,
      );
      final fill = _fill('shoulders');
      canvas.drawPath(path, skinPaint);
      if (fill != null) canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(path, outlinePaint);
    }

    // Arms.
    for (final side in [-1, 1]) {
      final upper = _limb(
        cx + side * w * 0.30,
        w * 0.115,
        w * 0.095,
        h * 0.195,
        h * 0.335,
      );
      final fill = _fill(front ? 'biceps' : 'triceps');
      canvas.drawPath(upper, skinPaint);
      if (fill != null) canvas.drawPath(upper, Paint()..color = fill);
      canvas.drawPath(upper, outlinePaint);

      final fore = _limb(
        cx + side * w * 0.31,
        w * 0.09,
        w * 0.07,
        h * 0.335,
        h * 0.46,
      );
      canvas.drawPath(fore, skinPaint);
      canvas.drawPath(fore, outlinePaint);
    }

    // Legs.
    for (final side in [-1, 1]) {
      final thigh = _limb(
        cx + side * w * 0.105,
        w * 0.165,
        w * 0.115,
        h * 0.555,
        h * 0.735,
      );
      final thighFill = _fill('legs');
      canvas.drawPath(thigh, skinPaint);
      if (thighFill != null) {
        canvas.drawPath(thigh, Paint()..color = thighFill);
      }
      canvas.drawPath(thigh, outlinePaint);

      final calf = _limb(
        cx + side * w * 0.11,
        w * 0.115,
        w * 0.065,
        h * 0.735,
        h * 0.94,
      );
      final calfFill = _fill('calves');
      canvas.drawPath(calf, skinPaint);
      if (calfFill != null) canvas.drawPath(calf, Paint()..color = calfFill);
      canvas.drawPath(calf, outlinePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BodyPainter old) =>
      old.front != front ||
      old.primary != primary ||
      old.secondary != secondary ||
      old.outline != outline;
}
