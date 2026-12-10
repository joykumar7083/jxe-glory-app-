import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

// ============================================================
// GLORY FX — premium "Glory updated" popup
// Shows +N with a count-up, spark burst and shockwave whenever
// total weekly glory goes up between two dashboard refreshes.
// ============================================================

const _fxBlue = Color(0xFF007AFF);
const _fxIndigo = Color(0xFF5E5CE6);
const _fxSky = Color(0xFF64B5FF);
const _fxGold = Color(0xFFFFD60A);
const _fxGreen = Color(0xFF34C759);

class GloryFx {
  static num? _last;
  static OverlayEntry? _entry;

  /// Call with the latest total weekly glory after each refresh.
  /// The first value only sets the baseline; later increases trigger the popup.
  static void observe(BuildContext context, num total) {
    final prev = _last;
    _last = total;
    if (prev == null) return;
    final gain = total - prev;
    if (gain <= 0) return;
    show(context, gain);
  }

  /// Show the popup for a given amount directly (also useful for testing).
  static void show(BuildContext context, num amount) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _entry?.remove();
    _entry = null;
    late OverlayEntry e;
    e = OverlayEntry(
      builder: (_) => _GloryPopup(
        amount: amount,
        onDone: () {
          if (identical(_entry, e)) _entry = null;
          e.remove();
        },
      ),
    );
    _entry = e;
    overlay.insert(e);
    HapticFeedback.heavyImpact();
  }
}

class _GloryPopup extends StatefulWidget {
  final num amount;
  final VoidCallback onDone;
  const _GloryPopup({required this.amount, required this.onDone});

  @override
  State<_GloryPopup> createState() => _GloryPopupState();
}

class _GloryPopupState extends State<_GloryPopup> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
  final _rng = Random();
  late final List<_Spark> _sparks;

  @override
  void initState() {
    super.initState();
    _sparks = List.generate(40, (_) => _Spark.random(_rng));
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final enter = Curves.easeOutBack.transform((t / .25).clamp(0.0, 1.0));
            final fadeOut = 1 - ((t - .85) / .15).clamp(0.0, 1.0);
            final countT = Curves.easeOutCubic.transform(((t - .15) / .55).clamp(0.0, 1.0));
            final shown = (widget.amount * countT).round();
            final burst = ((t - .12) / .88).clamp(0.0, 1.0);

            return IgnorePointer(
              child: Opacity(
                opacity: fadeOut,
                child: Stack(children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black.withOpacity(.18 * enter.clamp(0.0, 1.0)),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(painter: _BurstPainter(_sparks, burst)),
                  ),
                  Center(
                    child: Transform.scale(
                      scale: .6 + .4 * enter,
                      child: Opacity(
                        opacity: enter.clamp(0.0, 1.0),
                        child: _card(shown),
                      ),
                    ),
                  ),
                ]),
              ),
            );
          },
        ),
      );

  Widget _card(int shown) => Container(
        width: 270,
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_fxSky, _fxBlue, _fxIndigo],
          ),
          border: Border.all(color: Colors.white.withOpacity(.35)),
          boxShadow: [
            BoxShadow(color: _fxBlue.withOpacity(.45), blurRadius: 42, offset: const Offset(0, 18)),
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(.22),
              boxShadow: [BoxShadow(color: _fxGold.withOpacity(.5), blurRadius: 22)],
            ),
            child: const Icon(Icons.bolt_rounded, color: _fxGold, size: 34),
          ),
          const SizedBox(height: 14),
          const Text(
            'GLORY UPDATED',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            child: Text(
              '+${NumberFormat.decimalPattern().format(shown)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 52,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.5,
                shadows: [Shadow(color: Color(0x553D9BFF), blurRadius: 18)],
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'GLORY',
            style: TextStyle(color: _fxGold, fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 3),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.trending_up_rounded, color: Colors.white, size: 15),
              SizedBox(width: 6),
              Text(
                'Next level loading',
                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ]),
          ),
        ]),
      );
}

class _Spark {
  final double angle;
  final double distance;
  final double size;
  final double spin;
  final Color color;

  const _Spark(this.angle, this.distance, this.size, this.spin, this.color);

  static const _palette = [_fxSky, Colors.white, _fxGold, _fxGreen, _fxIndigo];

  factory _Spark.random(Random r) => _Spark(
        r.nextDouble() * 2 * pi,
        130 + r.nextDouble() * 200,
        5 + r.nextDouble() * 6,
        r.nextDouble() * pi,
        _palette[r.nextInt(_palette.length)],
      );
}

class _BurstPainter extends CustomPainter {
  final List<_Spark> sparks;
  final double p;
  _BurstPainter(this.sparks, this.p);

  @override
  void paint(Canvas canvas, Size size) {
    if (p <= 0) return;
    final center = size.center(Offset.zero);
    final ease = Curves.easeOutCubic.transform(p);
    final fade = (1 - p).clamp(0.0, 1.0);

    // Shockwave ring
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * (1 - p) + 1
      ..color = _fxSky.withOpacity(.6 * fade);
    canvas.drawCircle(center, 90 + 260 * ease, ring);

    // Sparks
    for (final s in sparks) {
      final d = s.distance * ease;
      final pos = center + Offset(cos(s.angle), sin(s.angle)) * d;
      final paint = Paint()..color = s.color.withOpacity(fade);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(s.spin + p * 6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s.size, height: s.size * .45),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) => old.p != p;
}
