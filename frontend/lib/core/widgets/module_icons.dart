import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Minimalist line icons for the game modules, drawn to match Material icons
/// (same size and color as the surrounding [IconTheme]).
enum ModuleIconKind {
  /// La Loba: a poker spade.
  spade,

  /// Dardos: a dartboard.
  dartboard,

  /// Truco: the ace of swords of the Spanish deck.
  swordAce,
}

class ModuleIcon extends StatelessWidget {
  final ModuleIconKind kind;
  final double? size;
  final Color? color;

  const ModuleIcon(this.kind, {super.key, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final iconSize = size ?? theme.size ?? 24;
    final iconColor = color ?? theme.color ?? Colors.black87;
    return SizedBox(
      width: iconSize,
      height: iconSize,
      child: CustomPaint(painter: _ModuleIconPainter(kind, iconColor)),
    );
  }
}

class _ModuleIconPainter extends CustomPainter {
  final ModuleIconKind kind;
  final Color color;

  _ModuleIconPainter(this.kind, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Draw on a 24x24 grid, like Material icons.
    canvas.scale(size.width / 24, size.height / 24);
    switch (kind) {
      case ModuleIconKind.spade:
        _spade(canvas);
        break;
      case ModuleIconKind.dartboard:
        _dartboard(canvas);
        break;
      case ModuleIconKind.swordAce:
        _swordAce(canvas);
        break;
    }
  }

  Paint get _fill => Paint()
    ..color = color
    ..isAntiAlias = true;

  Paint _stroke(double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  void _spade(Canvas canvas) {
    final path = Path()
      ..moveTo(12, 2.5)
      ..cubicTo(9, 6.5, 3.5, 9, 3.5, 13)
      ..cubicTo(3.5, 15.8, 5.6, 17.4, 7.8, 17.4)
      ..cubicTo(9.4, 17.4, 10.6, 16.6, 11.2, 15.6)
      ..cubicTo(11, 17.8, 10.2, 19.6, 8.5, 21.5)
      ..lineTo(15.5, 21.5)
      ..cubicTo(13.8, 19.6, 13, 17.8, 12.8, 15.6)
      ..cubicTo(13.4, 16.6, 14.6, 17.4, 16.2, 17.4)
      ..cubicTo(18.4, 17.4, 20.5, 15.8, 20.5, 13)
      ..cubicTo(20.5, 9, 15, 6.5, 12, 2.5)
      ..close();
    canvas.drawPath(path, _fill);
  }

  void _dartboard(Canvas canvas) {
    const center = Offset(11, 13);
    canvas.drawCircle(center, 8.5, _stroke(1.6));
    canvas.drawCircle(center, 5, _stroke(1.4));
    canvas.drawCircle(center, 1.8, _fill);
    // The dart, stuck in the bullseye from the top right.
    canvas.drawLine(center, const Offset(20, 4), _stroke(1.6));
    final flight = Path()
      ..moveTo(20, 4)
      ..lineTo(22.5, 3.2)
      ..lineTo(21.2, 5.6)
      ..close()
      ..moveTo(20, 4)
      ..lineTo(20.8, 1.5)
      ..lineTo(18.4, 2.8)
      ..close();
    canvas.drawPath(flight, _fill);
  }

  void _swordAce(Canvas canvas) {
    // Card outline.
    final card = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4.5, 1.5, 15, 21),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(card, _stroke(1.4));

    // The sword, slightly tilted like the Spanish "ancho de espadas".
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(-math.pi / 14);
    final blade = Path()
      ..moveTo(0, -8)
      ..lineTo(1.3, -6)
      ..lineTo(1.1, 3)
      ..lineTo(-1.1, 3)
      ..lineTo(-1.3, -6)
      ..close();
    canvas.drawPath(blade, _fill);
    // Cross guard and grip.
    canvas.drawLine(const Offset(-4, 3.6), const Offset(4, 3.6), _stroke(1.6));
    canvas.drawLine(const Offset(0, 4), const Offset(0, 7), _stroke(1.6));
    canvas.drawCircle(const Offset(0, 7.8), 1.1, _fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ModuleIconPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}
