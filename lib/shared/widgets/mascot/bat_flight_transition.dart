import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';

/// Set true right when user initiates login so POKA7Scaffold mounts with the
/// Bat flight transition immediately on frame 0 after GoRouter redirects.
final batFlightTransitionActiveProvider = StateProvider<bool>((ref) => false);

/// Pre-initializes `assets/videos/bat_transition.mp4` while the user is on
/// LoginScreen so the video plays instantly with zero cold-start delay.
class BatTransitionVideoPreloader {
  BatTransitionVideoPreloader._();

  static const String assetPath = 'assets/videos/bat_transition.mp4';
  static VideoPlayerController? _cached;
  static Future<VideoPlayerController?>? _inflight;

  /// Starts preloading `bat_transition.mp4` in the background (safe to call repeatedly).
  static Future<VideoPlayerController?> preload() {
    if (_cached != null && _cached!.value.isInitialized) {
      return Future.value(_cached);
    }
    if (_inflight != null) return _inflight!;

    _inflight = _loadInternal();
    return _inflight!;
  }

  static Future<VideoPlayerController?> _loadInternal() async {
    try {
      await rootBundle.load(assetPath);
      final controller = VideoPlayerController.asset(
        assetPath,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      await controller.initialize();
      await controller.setLooping(false);
      await controller.setVolume(0.0);
      await controller.seekTo(Duration.zero);
      _cached = controller;
      return controller;
    } catch (_) {
      return null;
    } finally {
      _inflight = null;
    }
  }

  /// Hands off ownership of the preloaded controller to the overlay widget.
  static Future<VideoPlayerController?> takeOrLoad() async {
    if (_cached != null && _cached!.value.isInitialized) {
      final c = _cached;
      _cached = null;
      return c;
    }
    final loaded = await preload();
    if (identical(_cached, loaded)) {
      _cached = null;
    }
    return loaded;
  }

  static Future<void> disposeCached() async {
    final c = _cached;
    _cached = null;
    if (c != null) {
      await c.dispose();
    }
  }
}

/// Full-screen Login-to-Dashboard flight transition overlay.
///
/// - Uses the pre-initialized `assets/videos/bat_transition.mp4` if available,
///   automatically trimmed at [maxVideoPlayback] (2.8s) with a smooth fade-out
///   so trailing black frames are never shown.
/// - Fully disposes its hardware video decoder BEFORE releasing the Dashboard's
///   [BatAmbientBackground] loop to prevent Android MediaCodec conflicts.
class BatFlightTransitionOverlay extends ConsumerStatefulWidget {
  const BatFlightTransitionOverlay({super.key});

  @override
  ConsumerState<BatFlightTransitionOverlay> createState() =>
      _BatFlightTransitionOverlayState();
}

class _BatFlightTransitionOverlayState
    extends ConsumerState<BatFlightTransitionOverlay>
    with TickerProviderStateMixin {
  static const Duration maxVideoPlayback = Duration(milliseconds: 2800);
  static const Duration fadeOutLead = Duration(milliseconds: 350);

  VideoPlayerController? _videoController;
  bool _videoActive = false;
  bool _finished = false;
  Timer? _trimTimer;
  Timer? _fadeTimer;

  late final AnimationController _fallbackController;
  late final AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _fallbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    );
    _fadeController = AnimationController(
      vsync: this,
      duration: fadeOutLead,
      value: 1.0,
    );
    _startTransition();
  }

  Future<void> _startTransition() async {
    final controller = await BatTransitionVideoPreloader.takeOrLoad();
    if (!mounted || _finished) {
      await controller?.dispose();
      return;
    }

    if (controller != null && controller.value.isInitialized) {
      _videoController = controller;
      await controller.seekTo(Duration.zero);
      await controller.setLooping(false);
      await controller.setVolume(0.0);

      if (!mounted || _finished) {
        await controller.dispose();
        _videoController = null;
        return;
      }

      setState(() => _videoActive = true);

      // Listen for trimmed cutoff at 2.8s (or natural end if video is shorter)
      controller.addListener(_onVideoTick);

      // Start smooth fade-out right before the 2.8s cutoff
      _fadeTimer = Timer(maxVideoPlayback - fadeOutLead, () {
        if (mounted && !_finished) {
          _fadeController.reverse();
        }
      });

      // Hard failsafe timer so the transition never stalls or lingers on black
      _trimTimer = Timer(maxVideoPlayback + const Duration(milliseconds: 100), _finish);

      await controller.play();
      return;
    }

    // Procedural fallback if assets/videos/bat_transition.mp4 is absent
    _fallbackController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _finish();
      }
    });
    await _fallbackController.forward();
  }

  void _onVideoTick() {
    final c = _videoController;
    if (c == null || _finished) return;
    final v = c.value;
    if (!v.isInitialized) return;

    final effectiveEnd =
        v.duration < maxVideoPlayback ? v.duration : maxVideoPlayback;
    if (v.position >= effectiveEnd) {
      _finish();
    }
  }

  Future<void> _finish() async {
    if (_finished) return;
    _finished = true;
    _trimTimer?.cancel();
    _fadeTimer?.cancel();

    final c = _videoController;
    _videoController = null;
    if (c != null) {
      c.removeListener(_onVideoTick);
      try {
        await c.pause();
        await c.dispose();
      } catch (_) {
        // Ignore platform disposal race.
      }
    }

    if (mounted) {
      ref.read(batFlightTransitionActiveProvider.notifier).state = false;
    }
  }

  @override
  void dispose() {
    _finished = true;
    _trimTimer?.cancel();
    _fadeTimer?.cancel();
    final c = _videoController;
    _videoController = null;
    if (c != null) {
      c.removeListener(_onVideoTick);
      c.dispose();
    }
    _fallbackController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_videoActive && _videoController != null) {
      return FadeTransition(
        opacity: _fadeController,
        child: Material(
          color: AppColors.pureBlack,
          child: SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _videoController!.value.size.width,
                height: _videoController!.value.size.height,
                child: VideoPlayer(_videoController!),
              ),
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _fallbackController,
      builder: (context, _) {
        final v = _fallbackController.value;
        final overlayOpacity =
            v < 0.72 ? 1.0 : ((1.0 - v) / 0.28).clamp(0.0, 1.0);
        return Opacity(
          opacity: overlayOpacity,
          child: Material(
            color: AppColors.pureBlack,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _FlightLaunchPainter(progress: v),
                ),
                Positioned(
                  bottom: 64,
                  left: 16,
                  right: 16,
                  child: Opacity(
                    opacity: (1.0 - v * 1.4).clamp(0.0, 1.0),
                    child: Text(
                      '// LINK ESTABLISHED — LAUNCHING DECK',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.badge.copyWith(
                        color: AppColors.matrixGreen,
                        letterSpacing: 1.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FlightLaunchPainter extends CustomPainter {
  final double progress;

  const _FlightLaunchPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final startY = size.height * 0.48;

    final launchT = ((progress - 0.38) / 0.62).clamp(0.0, 1.0);
    final easedLaunch = Curves.easeInExpo.transform(launchT);

    final batX = cx - easedLaunch * (size.width * 0.36);
    final batY = startY - easedLaunch * (size.height * 0.44);
    final scale = (1.0 + progress * 0.15) * (1.0 - easedLaunch * 0.62);
    final batSize = 150.0 * scale;

    final particlePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 26; i++) {
      final seed = i * 1.618;
      final spreadX = math.sin(seed * 7.3) * 44 * (0.3 + launchT);
      final trailY = batY + 18 + (i * 11.0 * (0.2 + launchT * 1.6));
      final pAlpha = ((1.0 - i / 26.0) *
              (0.35 + launchT * 0.65) *
              (1.0 - easedLaunch * 0.5))
          .clamp(0.0, 1.0);
      particlePaint.color = AppColors.matrixGreen.withValues(alpha: pAlpha);
      final s = 2.0 + (i % 3) * 1.4;
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(batX + spreadX, trailY),
          width: s,
          height: s * 2.2,
        ),
        particlePaint,
      );
    }

    if (progress < 0.65) {
      final ringT = (progress / 0.65).clamp(0.0, 1.0);
      final ringPaint = Paint()
        ..color = AppColors.matrixGreen.withValues(alpha: (1.0 - ringT) * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(
        Offset(cx, startY),
        36 + ringT * 150,
        ringPaint,
      );
    }

    canvas.save();
    canvas.translate(batX, batY);
    final flap = math.sin(progress * math.pi * 10) * batSize * 0.14;
    final w = batSize;
    final h = batSize;

    final glow = Paint()
      ..color = AppColors.matrixGreen.withValues(alpha: 0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;

    final stroke = Paint()
      ..color = AppColors.matrixGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    final fill = Paint()
      ..color = const Color(0xFF0D1D12)
      ..style = PaintingStyle.fill;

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

    for (final p in [wing(-1), wing(1), body]) {
      canvas.drawPath(p, glow);
      canvas.drawPath(p, fill);
      canvas.drawPath(p, stroke);
    }

    final eye = Paint()..color = const Color(0xFFB4FFC8);
    canvas.drawCircle(Offset(-w * 0.05, -h * 0.07), w * 0.02, eye);
    canvas.drawCircle(Offset(w * 0.05, -h * 0.07), w * 0.02, eye);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FlightLaunchPainter old) =>
      old.progress != progress;
}
