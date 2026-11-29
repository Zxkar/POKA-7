import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import 'bat_mascot_state.dart';

/// Angular, flat cyberpunk vector bat mascot with circuit-board wing traces
/// and glowing eyes driven by [BatState].
class BatMascot extends ConsumerStatefulWidget {
  final double size;
  final BatState? overrideState;
  final bool ambientIdleOpacity;

  const BatMascot({
    super.key,
    this.size = 56,
    this.overrideState,
    this.ambientIdleOpacity = true,
  });

  @override
  ConsumerState<BatMascot> createState() => _BatMascotState();
}

class _BatMascotState extends ConsumerState<BatMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncControllerSpeed(BatState batState) {
    final targetDuration = switch (batState) {
      BatState.anomaly => const Duration(milliseconds: 220),
      BatState.activeAttack => const Duration(milliseconds: 700),
      BatState.sc1Complete => const Duration(milliseconds: 450),
      BatState.offline => const Duration(milliseconds: 3600),
      BatState.idle => const Duration(milliseconds: 2400),
    };
    if (_controller.duration != targetDuration) {
      _controller.duration = targetDuration;
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      } else {
        _controller.repeat(reverse: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final override = widget.overrideState;
    final BatState state = override ?? ref.watch(batStateProvider);
    _syncControllerSpeed(state);

    final double opacity = switch (state) {
      BatState.idle => widget.ambientIdleOpacity ? 0.15 : 0.92,
      BatState.offline => 0.45,
      _ => 1.0,
    };

    Widget painted = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          size: Size.square(widget.size),
          painter: _CyberBatPainter(
            batState: state,
            animValue: _controller.value,
          ),
        );
      },
    );

    if (state == BatState.offline) {
      painted = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0,      0,      0,      1, 0,
        ]),
        child: painted,
      );
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: opacity,
      child: painted,
    );
  }
}

class _CyberBatPainter extends CustomPainter {
  final BatState batState;
  final double animValue;

  const _CyberBatPainter({
    required this.batState,
    required this.animValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.52;

    // Wing deflection angle / vertical offset per state
    final double wingLift = switch (batState) {
      BatState.idle => (animValue - 0.5) * h * 0.06,
      BatState.activeAttack => -h * 0.10 + math.sin(animValue * math.pi) * -h * 0.04,
      BatState.anomaly => (animValue - 0.5) * h * 0.26,
      BatState.sc1Complete => -h * 0.05,
      BatState.offline => h * 0.14, // drooping
    };

    final Color accentColor = switch (batState) {
      BatState.idle => AppColors.matrixGreen,
      BatState.activeAttack => AppColors.redAlert,
      BatState.anomaly =>
        animValue > 0.5 ? AppColors.amber : AppColors.redAlert,
      BatState.sc1Complete => AppColors.matrixGreen,
      BatState.offline => AppColors.statusOffline,
    };

    final bodyFill = Paint()
      ..color = AppColors.surfaceRaised
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, w * 0.022)
      ..strokeJoin = StrokeJoin.miter;

    final circuitPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, w * 0.012);

    final nodePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    // Left angular wing
    final leftWing = Path()
      ..moveTo(cx - w * 0.08, cy - h * 0.05)
      ..lineTo(cx - w * 0.28, cy - h * 0.24 + wingLift * 0.6)
      ..lineTo(cx - w * 0.47, cy - h * 0.16 + wingLift)
      ..lineTo(cx - w * 0.36, cy + h * 0.04 + wingLift * 0.7)
      ..lineTo(cx - w * 0.42, cy + h * 0.18 + wingLift * 0.5)
      ..lineTo(cx - w * 0.24, cy + h * 0.10 + wingLift * 0.3)
      ..lineTo(cx - w * 0.10, cy + h * 0.14)
      ..close();

    // Right angular wing (mirrored)
    final rightWing = Path()
      ..moveTo(cx + w * 0.08, cy - h * 0.05)
      ..lineTo(cx + w * 0.28, cy - h * 0.24 + wingLift * 0.6)
      ..lineTo(cx + w * 0.47, cy - h * 0.16 + wingLift)
      ..lineTo(cx + w * 0.36, cy + h * 0.04 + wingLift * 0.7)
      ..lineTo(cx + w * 0.42, cy + h * 0.18 + wingLift * 0.5)
      ..lineTo(cx + w * 0.24, cy + h * 0.10 + wingLift * 0.3)
      ..lineTo(cx + w * 0.10, cy + h * 0.14)
      ..close();

    // Draw wings
    canvas.drawPath(leftWing, bodyFill);
    canvas.drawPath(rightWing, bodyFill);
    canvas.drawPath(leftWing, outlinePaint);
    canvas.drawPath(rightWing, outlinePaint);

    // PCB circuit traces on left & right wing membranes
    void drawWingCircuits(double dir) {
      final p1 = Offset(cx + dir * w * 0.14, cy - h * 0.02 + wingLift * 0.2);
      final p2 = Offset(cx + dir * w * 0.26, cy - h * 0.10 + wingLift * 0.5);
      final p3 = Offset(cx + dir * w * 0.37, cy - h * 0.10 + wingLift * 0.8);
      final p4 = Offset(cx + dir * w * 0.22, cy + h * 0.04 + wingLift * 0.35);
      final p5 = Offset(cx + dir * w * 0.33, cy + h * 0.04 + wingLift * 0.55);

      canvas.drawLine(p1, p2, circuitPaint);
      canvas.drawLine(p2, p3, circuitPaint);
      canvas.drawLine(p1, p4, circuitPaint);
      canvas.drawLine(p4, p5, circuitPaint);

      final r = math.max(1.2, w * 0.018);
      canvas.drawCircle(p2, r, nodePaint);
      canvas.drawCircle(p3, r, nodePaint);
      canvas.drawCircle(p5, r, nodePaint);
    }

    drawWingCircuits(-1);
    drawWingCircuits(1);

    // Angular head + ears + torso diamond
    final headBody = Path()
      ..moveTo(cx, cy - h * 0.16)
      ..lineTo(cx - w * 0.08, cy - h * 0.29) // left ear tip
      ..lineTo(cx - w * 0.12, cy - h * 0.10)
      ..lineTo(cx - w * 0.09, cy + h * 0.12)
      ..lineTo(cx, cy + h * 0.26) // tail tip
      ..lineTo(cx + w * 0.09, cy + h * 0.12)
      ..lineTo(cx + w * 0.12, cy - h * 0.10)
      ..lineTo(cx + w * 0.08, cy - h * 0.29) // right ear tip
      ..close();

    canvas.drawPath(headBody, bodyFill);
    canvas.drawPath(headBody, outlinePaint);

    // Glowing angular eyes
    final Color eyeColor = switch (batState) {
      BatState.activeAttack => AppColors.redAlert,
      BatState.anomaly => AppColors.amber,
      BatState.sc1Complete => AppColors.matrixGreen,
      BatState.offline => AppColors.textDim,
      BatState.idle => AppColors.matrixGreen,
    };

    final double glowRadius = switch (batState) {
      BatState.activeAttack || BatState.sc1Complete => w * 0.06,
      BatState.anomaly => w * 0.05,
      _ => w * 0.025,
    };

    final eyeGlow = Paint()
      ..color = eyeColor.withValues(alpha: 0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowRadius);

    final eyePaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.fill;

    final leftEye = Path()
      ..moveTo(cx - w * 0.075, cy - h * 0.09)
      ..lineTo(cx - w * 0.022, cy - h * 0.065)
      ..lineTo(cx - w * 0.062, cy - h * 0.05)
      ..close();

    final rightEye = Path()
      ..moveTo(cx + w * 0.075, cy - h * 0.09)
      ..lineTo(cx + w * 0.022, cy - h * 0.065)
      ..lineTo(cx + w * 0.062, cy - h * 0.05)
      ..close();

    if (batState != BatState.offline) {
      canvas.drawPath(leftEye, eyeGlow);
      canvas.drawPath(rightEye, eyeGlow);
    }
    canvas.drawPath(leftEye, eyePaint);
    canvas.drawPath(rightEye, eyePaint);
  }

  @override
  bool shouldRepaint(covariant _CyberBatPainter oldDelegate) {
    return oldDelegate.batState != batState || oldDelegate.animValue != animValue;
  }
}
