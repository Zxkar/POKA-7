import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../../../app/theme/app_colors.dart';
import 'bat_flight_transition.dart';
import 'bat_mascot_state.dart';

/// Impulse counter incremented on user swipe/tap so the ambient Bat reacts dynamically.
final batInteractionPulseProvider = StateProvider<int>((ref) => 0);

/// Option C Ambient Background:
/// - Defers initializing/playing `assets/videos/bat_loop_bg.mp4` until
///   [batFlightTransitionActiveProvider] is `false` so Android MediaCodec never
///   contends between `bat_transition.mp4` and `bat_loop_bg.mp4` across Logout → Re-login.
/// - Re-enforces `setLooping(true)`, `setVolume(0)`, and `play()` after mount,
///   after transition end, and on app lifecycle resume.
/// - Seamlessly falls back to a smooth maneuvering procedural Bat while initializing
///   or if `bat_loop_bg.mp4` is absent.
class BatAmbientBackground extends ConsumerStatefulWidget {
  const BatAmbientBackground({super.key});

  @override
  ConsumerState<BatAmbientBackground> createState() =>
      _BatAmbientBackgroundState();
}

class _BatAmbientBackgroundState extends ConsumerState<BatAmbientBackground>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const String _assetPath = 'assets/videos/bat_loop_bg.mp4';

  VideoPlayerController? _videoController;
  bool _videoReady = false;
  bool _initializing = false;
  bool _assetUnavailable = false;
  late final AnimationController _flightController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _flightController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final transitionActive = ref.read(batFlightTransitionActiveProvider);
      if (!transitionActive) {
        _ensureVideoPlaying();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final transitionActive = ref.read(batFlightTransitionActiveProvider);
      if (!transitionActive) {
        _ensureVideoPlaying();
      }
    }
  }

  Future<void> _ensureVideoPlaying() async {
    if (_assetUnavailable || !mounted) return;

    if (_videoReady && _videoController != null) {
      final c = _videoController!;
      if (!c.value.isLooping) await c.setLooping(true);
      if (c.value.volume != 0.0) await c.setVolume(0.0);
      if (!c.value.isPlaying) await c.play();
      return;
    }

    if (_initializing) return;
    _initializing = true;

    try {
      await rootBundle.load(_assetPath);
      final controller = VideoPlayerController.asset(
        _assetPath,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0.0);

      if (!mounted) {
        await controller.dispose();
        return;
      }

      // If transition re-activated while initializing, hold paused until it ends
      final transitionActive = ref.read(batFlightTransitionActiveProvider);
      setState(() {
        _videoController = controller;
        _videoReady = true;
      });
      if (!transitionActive) {
        await controller.play();
      }
    } catch (_) {
      _assetUnavailable = true;
    } finally {
      _initializing = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final c = _videoController;
    _videoController = null;
    c?.dispose();
    _flightController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _syncSpeed(BatState state) {
    final targetSpeed = switch (state) {
      BatState.anomaly => 1.8,
      BatState.activeAttack => 1.45,
      BatState.sc1Complete => 1.3,
      BatState.offline => 0.45,
      BatState.idle => 1.0,
    };

    if (_videoReady && _videoController != null && _videoController!.value.isPlaying) {
      if ((_videoController!.value.playbackSpeed - targetSpeed).abs() > 0.05) {
        _videoController!.setPlaybackSpeed(targetSpeed);
      }
    }

    final flightMs = (7000 / targetSpeed).round();
    if (_flightController.duration?.inMilliseconds != flightMs) {
      _flightController.duration = Duration(milliseconds: flightMs);
      _flightController.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final batState = ref.watch(batStateProvider);

    ref.listen<int>(batInteractionPulseProvider, (_, _) {
      _pulseController.forward(from: 0);
    });

    // Coordinate strictly with BatFlightTransitionOverlay so Android MediaCodec
    // never runs both videos concurrently and always resumes cleanly after re-login.
    ref.listen<bool>(batFlightTransitionActiveProvider, (prev, isActive) {
      if (isActive) {
        _videoController?.pause();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _ensureVideoPlaying();
        });
      }
    });

    _syncSpeed(batState);

    final Color tintColor = switch (batState) {
      BatState.activeAttack => AppColors.redAlert,
      BatState.anomaly => AppColors.amber,
      BatState.sc1Complete => AppColors.cyan,
      BatState.offline => AppColors.statusOffline,
      BatState.idle => AppColors.matrixGreen,
    };

    final double ambientOpacity = switch (batState) {
      BatState.activeAttack => 0.30,
      BatState.anomaly => 0.34,
      BatState.sc1Complete => 0.28,
      BatState.offline => 0.12,
      BatState.idle => 0.20,
    };

    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.pureBlack,
                gradient: RadialGradient(
                  center: const Alignment(0, -0.35),
                  radius: 1.15,
                  colors: [
                    tintColor.withValues(alpha: 0.08),
                    AppColors.pureBlack,
                  ],
                ),
              ),
            ),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 400),
              opacity: ambientOpacity,
              child: _videoReady && _videoController != null
                  ? AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final scale = 1.0 +
                            math.sin(_pulseController.value * math.pi) * 0.04;
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          tintColor.withValues(
                            alpha: batState == BatState.idle ? 0.12 : 0.55,
                          ),
                          BlendMode.srcATop,
                        ),
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: _videoController!.value.size.width,
                            height: _videoController!.value.size.height,
                            child: VideoPlayer(_videoController!),
                          ),
                        ),
                      ),
                    )
                  : AnimatedBuilder(
                      animation: Listenable.merge([
                        _flightController,
                        _pulseController,
                      ]),
                      builder: (context, _) {
                        return CustomPaint(
                          painter: _AmbientFlightBatPainter(
                            t: _flightController.value,
                            pulse: _pulseController.value,
                            accent: tintColor,
                            batState: batState,
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmbientFlightBatPainter extends CustomPainter {
  final double t;
  final double pulse;
  final Color accent;
  final BatState batState;

  const _AmbientFlightBatPainter({
    required this.t,
    required this.pulse,
    required this.accent,
    required this.batState,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final angle = t * 2 * math.pi;
    final dx = math.sin(angle) * size.width * 0.24;
    final dy = math.sin(2 * angle) * size.height * 0.09;
    final bankRoll = math.cos(angle) * 0.24;
    final depthScale = 0.88 +
        math.cos(angle) * 0.08 +
        math.sin(pulse * math.pi) * 0.10;

    final cx = size.width * 0.5 + dx;
    final cy = size.height * 0.44 + dy;
    final w = math.min(size.width, size.height) * 0.62 * depthScale;
    final h = w;

    final cycles = switch (batState) {
      BatState.anomaly => 12,
      BatState.activeAttack => 8,
      _ => 4,
    };
    final flap = math.sin(angle * cycles) * h * 0.085 +
        math.sin(pulse * math.pi) * -h * 0.06;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(bankRoll);

    final glowPaint = Paint()
      ..color = accent.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;

    final outlinePaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.miter;

    final fillPaint = Paint()
      ..color = AppColors.surface.withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;

    final circuitPaint = Paint()
      ..color = accent.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    Path wing(double dir) => Path()
      ..moveTo(dir * w * 0.08, -h * 0.05)
      ..lineTo(dir * w * 0.28, -h * 0.24 + flap * 0.6)
      ..lineTo(dir * w * 0.48, -h * 0.15 + flap)
      ..lineTo(dir * w * 0.36, h * 0.05 + flap * 0.7)
      ..lineTo(dir * w * 0.42, h * 0.18 + flap * 0.5)
      ..lineTo(dir * w * 0.24, h * 0.10 + flap * 0.3)
      ..lineTo(dir * w * 0.10, h * 0.14)
      ..close();

    final body = Path()
      ..moveTo(0, -h * 0.16)
      ..lineTo(-w * 0.08, -h * 0.29)
      ..lineTo(-w * 0.12, -h * 0.10)
      ..lineTo(-w * 0.09, h * 0.12)
      ..lineTo(0, h * 0.26)
      ..lineTo(w * 0.09, h * 0.12)
      ..lineTo(w * 0.12, -h * 0.10)
      ..lineTo(w * 0.08, -h * 0.29)
      ..close();

    for (final path in [wing(-1), wing(1), body]) {
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, outlinePaint);
    }

    for (final dir in [-1.0, 1.0]) {
      final p1 = Offset(dir * w * 0.14, -h * 0.02 + flap * 0.2);
      final p2 = Offset(dir * w * 0.26, -h * 0.10 + flap * 0.5);
      final p3 = Offset(dir * w * 0.37, -h * 0.10 + flap * 0.8);
      final p4 = Offset(dir * w * 0.22, h * 0.04 + flap * 0.35);
      final p5 = Offset(dir * w * 0.33, h * 0.04 + flap * 0.55);
      canvas.drawLine(p1, p2, circuitPaint);
      canvas.drawLine(p2, p3, circuitPaint);
      canvas.drawLine(p1, p4, circuitPaint);
      canvas.drawLine(p4, p5, circuitPaint);
    }

    final eyePaint = Paint()
      ..color = accent
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(Offset(-w * 0.048, -h * 0.072), w * 0.016, eyePaint);
    canvas.drawCircle(Offset(w * 0.048, -h * 0.072), w * 0.016, eyePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AmbientFlightBatPainter old) =>
      old.t != t ||
      old.pulse != pulse ||
      old.accent != accent ||
      old.batState != batState;
}
