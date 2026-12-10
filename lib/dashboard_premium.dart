import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

String _premiumNumber(num value) => NumberFormat.compact().format(value);

class PremiumGloryHero extends StatelessWidget {
  final num totalWeekly;
  final num weekGain;
  final int guildCount;

  const PremiumGloryHero({
    super.key,
    required this.totalWeekly,
    required this.weekGain,
    required this.guildCount,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = totalWeekly <= 0 ? 0.0 : (weekGain / totalWeekly).clamp(0.0, 1.0).toDouble();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF087BFF), Color(0xFF3157D5), Color(0xFF5946C8)],
        ),
        boxShadow: const [BoxShadow(color: Color(0x26007AFF), blurRadius: 24, offset: Offset(0, 12))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Text('GLORY OVERVIEW', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(color: Colors.white.withOpacity(.17), borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF6EF3A5), shape: BoxShape.circle)),
              const SizedBox(width: 6),
              const Text('LIVE', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
            ]),
          ),
        ]),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: _valueBlock('TOTAL WEEKLY GLORY', totalWeekly, Colors.white, 27)),
          const SizedBox(width: 12),
          Expanded(child: _valueBlock('WEEK GAIN', weekGain, const Color(0xFF8DFFBC), 24, prefix: '+')),
        ]),
        const SizedBox(height: 18),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            minHeight: 7,
            value: ratio,
            backgroundColor: Colors.white.withOpacity(.2),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF8DFFBC)),
          ),
        ),
        const SizedBox(height: 11),
        Row(children: [
          const Icon(Icons.shield_rounded, color: Colors.white70, size: 14),
          const SizedBox(width: 6),
          Text('$guildCount connected guilds', style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
          const Spacer(),
          Text('${(ratio * 100).toStringAsFixed(1)}% gain', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
        ]),
      ]),
    );
  }

  Widget _valueBlock(String label, num value, Color color, double size, {String prefix = ''}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .7)),
      const SizedBox(height: 5),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text('$prefix${_premiumNumber(value)}', style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900, letterSpacing: -1)),
      ),
    ]);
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
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 520;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: wide ? 4 : 2,
          crossAxisSpacing: 11,
          mainAxisSpacing: 11,
          childAspectRatio: wide ? 1.45 : 1.62,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.88),
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: Colors.white, width: 1.2),
              boxShadow: const [BoxShadow(color: Color(0x0D102A56), blurRadius: 18, offset: Offset(0, 7))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: item.color.withOpacity(.12), borderRadius: BorderRadius.circular(11)),
                child: Icon(item.icon, color: item.color, size: 19),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(_premiumNumber(item.value), style: const TextStyle(color: Color(0xFF101828), fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -.7)),
              ),
              Text(item.label, style: const TextStyle(color: Color(0xFF667085), fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          );
        },
      );
    });
  }
}
