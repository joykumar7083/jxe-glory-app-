import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ============================================================
// DASHBOARD PREMIUM — hero glory card + metric grid
// Self-contained: does not import main.dart (no circular import).
// ============================================================

const _pBlue = Color(0xFF007AFF);
const _pIndigo = Color(0xFF5E5CE6);
const _pSky = Color(0xFF64B5FF);
const _pGold = Color(0xFFFFD60A);
const _pInk = Color(0xFF0B1220);
const _pSub = Color(0xFF6B7280);

class PremiumGloryHero extends StatelessWidget {
  final num totalWeekly;
  final num weekGain;
  final int guildCount;
  const PremiumGloryHero({
    super.key,
    required this.totalWeekly,
    required this.weekGain,
    this.guildCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = totalWeekly <= 0 ? 0.0 : (weekGain / totalWeekly).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_pSky, _pBlue, _pIndigo],
        ),
        border: Border.all(color: Colors.white.withOpacity(.3)),
        boxShadow: [
          BoxShadow(color: _pBlue.withOpacity(.35), blurRadius: 30, offset: const Offset(0, 14)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text(
            'TOTAL WEEKLY GLORY',
            style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4),
          ),
          const Spacer(),
          const _LivePill(),
        ]),
        const SizedBox(height: 8),
        _CountText(
          value: totalWeekly,
          style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1),
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _glassChip(Icons.trending_up_rounded, '+${NumberFormat.decimalPattern().format(weekGain)} this week'),
          _glassChip(Icons.shield_rounded, '$guildCount guilds'),
        ]),
        const SizedBox(height: 18),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => LinearProgressIndicator(
              value: v,
              minHeight: 10,
              color: _pGold,
              backgroundColor: Colors.white.withOpacity(.22),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Week gain vs total',
          style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ]),
    );
  }
}

class PremiumMetric {
  final String label;
  final num value;
  final IconData icon;
  final Color color;
  const PremiumMetric(this.label, this.value, this.icon, this.color);
}

class PremiumMetricGrid extends StatelessWidget {
  final List<PremiumMetric> items;
  const PremiumMetricGrid({super.key, required this.items});

  @override
  Widget build(BuildContext context) => GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        childAspectRatio: 1.45,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: items.map(_tile).toList(),
      );

  Widget _tile(PremiumMetric m) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.72),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: m.color.withOpacity(.14), borderRadius: BorderRadius.circular(10)),
              child: Icon(m.icon, color: m.color, size: 18),
            ),
            _CountText(
              value: m.value,
              style: const TextStyle(color: _pInk, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.4),
            ),
            Text(
              m.label,
              style: const TextStyle(color: _pSub, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
}

// ---------- private helpers ----------

class _CountText extends StatelessWidget {
  final num value;
  final TextStyle style;
  const _CountText({required this.value, required this.style});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(NumberFormat.decimalPattern().format(v.round()), style: style),
        ),
      );
}

class _LivePill extends StatefulWidget {
  const _LivePill();
  @override
  State<_LivePill> createState() => _LivePillState();
}

class _LivePillState extends State<_LivePill> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.2), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.lerp(Colors.white54, Colors.white, _c.value),
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'LIVE',
            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1),
          ),
        ]),
      );
}

Widget _glassChip(IconData icon, String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(color: Colors.white.withOpacity(.2), borderRadius: BorderRadius.circular(14)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: Colors.white, size: 14),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
