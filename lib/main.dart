import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// ============================================================
// THEME
// ============================================================
class T {
  static const blue = Color(0xFF007AFF);
  static const indigo = Color(0xFF5E5CE6);
  static const cyan = Color(0xFF32ADE6);
  static const ink = Color(0xFF0B1220);
  static const sub = Color(0xFF6B7280);
  static const green = Color(0xFF34C759);
  static const orange = Color(0xFFFF9F0A);
  static const red = Color(0xFFFF3B30);
  static const telegram = Color(0xFF229ED9);
  static const bgTop = Color(0xFFE9F1FF);
  static const bgBottom = Color(0xFFF7F8FC);
  static const navPad = 112.0;
}

TextStyle tBold(double s, {Color c = T.ink}) =>
    TextStyle(fontSize: s, fontWeight: FontWeight.w800, color: c, letterSpacing: -0.3);
TextStyle tSub([double s = 12]) =>
    TextStyle(fontSize: s, color: T.sub, fontWeight: FontWeight.w500);
TextStyle tLabel() => const TextStyle(
    fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.1, color: T.sub);

// ============================================================
// API
// ============================================================
class API {
  static const base = 'https://yuta-gloryy.up.railway.app/';
  static late Dio d;

  static Future<void> init() async {
    final p = await getApplicationDocumentsDirectory();
    final j = PersistCookieJar(storage: FileStorage('${p.path}/yuta_session/'));
    d = Dio(BaseOptions(
      baseUrl: base,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
    ));
    d.interceptors.add(CookieManager(j));
  }

  static Future<Map<String, dynamic>> get(String p) async {
    final r = await d.get(p);
    return m(r.data);
  }

  static Future<Map<String, dynamic>> post(String p, Map<String, dynamic> b) async {
    final r = await d.post(p, data: b);
    return m(r.data);
  }

  static Map<String, dynamic> m(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : {};
}

// ============================================================
// HELPERS
// ============================================================
List<dynamic> list(dynamic x) => x is List ? x : [];
num number(dynamic x) => x is num ? x : (num.tryParse('$x') ?? 0);
String fmt(dynamic x) => NumberFormat.compact().format(number(x));
String val(Map m, String k, String d) =>
    m[k] == null || m[k].toString().isEmpty ? d : m[k].toString();
num valn(Map m, String k, num d) => m[k] is num ? m[k] as num : (num.tryParse('${m[k]}') ?? d);
String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
String aidOf(Map b) => val(b, 'account_id', val(b, 'accountId', val(b, 'id', '—')));
String uidOf(Map b) => val(b, 'auth_uid', val(b, 'uid', val(b, 'player_uid', '—')));
String passOf(Map b) => val(b, 'password', val(b, 'account_password', '—'));
String tokOf(Map b) => val(b, 'jwt_token', val(b, 'jwt', val(b, 'access_token', val(b, 'token', '—'))));

Color statusColor(String s) {
  final v = s.toUpperCase();
  if (v.contains('MATCH') || v.contains('ONLINE') || v.contains('RUNNING')) return T.green;
  if (v.contains('PAUSE')) return T.orange;
  if (v.contains('ERROR') || v.contains('OFFLINE')) return T.red;
  return T.sub;
}

Map<String, List<Map>> groupTeamsByClan(List<dynamic> input) {
  final out = <String, List<Map>>{};
  for (final raw in input) {
    final t = API.m(raw);
    final id = (t['clan_id'] ?? API.m(t['clan_info'])['clan_id'] ?? t['group_id'] ?? 'unknown').toString();
    out.putIfAbsent(id, () => []).add(t);
  }
  return out;
}

// ============================================================
// GLASS / PRIMITIVES
// ============================================================
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double sigma;
  final double alpha;
  const Glass({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding = const EdgeInsets.all(16),
    this.sigma = 28,
    this.alpha = .62,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 28, offset: Offset(0, 12))],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(alpha + .18),
                  Colors.white.withOpacity(alpha - .12),
                ],
              ),
              border: Border.all(color: Colors.white.withOpacity(.75), width: 1),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Press({super.key, required this.child, this.onTap});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) {
          setState(() => _down = false);
          HapticFeedback.selectionClick();
          widget.onTap?.call();
        },
        onTapCancel: () => setState(() => _down = false),
        child: AnimatedScale(
          scale: _down ? .95 : 1.0,
          duration: const Duration(milliseconds: 110),
          child: widget.child,
        ),
      );
}

class _Blob extends StatelessWidget {
  final double s;
  final Color color;
  const _Blob(this.s, this.color);
  @override
  Widget build(BuildContext context) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withOpacity(0)]),
        ),
      );
}

class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Stack(children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [T.bgTop, T.bgBottom],
              ),
            ),
          ),
        ),
        const Positioned(top: -120, left: -90, child: _Blob(280, Color(0x66007AFF))),
        const Positioned(top: 180, right: -120, child: _Blob(260, Color(0x555E5CE6))),
        const Positioned(bottom: -100, left: -40, child: _Blob(240, Color(0x4432ADE6))),
        Positioned.fill(child: child),
      ]);
}

class Brand extends StatelessWidget {
  final double size;
  const Brand({super.key, this.size = 52});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF64B5FF), T.blue, T.indigo],
          ),
          borderRadius: BorderRadius.circular(size * .3),
          boxShadow: [
            BoxShadow(color: T.blue.withOpacity(.35), blurRadius: size * .4, offset: Offset(0, size * .14)),
          ],
        ),
        child: Center(
          child: Text('Y',
              style: TextStyle(color: Colors.white, fontSize: size * .5, fontWeight: FontWeight.w800)),
        ),
      );
}

class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  const GradientButton({super.key, required this.label, this.onTap, this.icon});
  @override
  Widget build(BuildContext context) => Press(
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: onTap == null ? .6 : 1,
          duration: const Duration(milliseconds: 200),
          child: Container(
            height: 54,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF3D9BFF), T.blue, T.indigo],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: T.blue.withOpacity(.35), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, color: Colors.white, size: 18), const SizedBox(width: 8)],
                Text(label,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
              ],
            ),
          ),
        ),
      );
}

Widget heading(String a, String b) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(a, style: tBold(22)),
        const SizedBox(height: 2),
        Text(b, style: tSub(12)),
      ]),
    );

Widget emptyState(String t) => Glass(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.inbox_rounded, color: T.sub, size: 34),
            const SizedBox(height: 8),
            Text(t, style: tSub(13)),
          ]),
        ),
      ),
    );

Widget chip(String t, IconData i, VoidCallback f, Color col) => Press(
      onTap: f,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(color: col.withOpacity(.11), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 14, color: col),
          const SizedBox(width: 5),
          Text(t, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: col)),
        ]),
      ),
    );

Widget stat(String a, String b, {Color? color}) => Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(a, style: tLabel().copyWith(fontSize: 9)),
        const SizedBox(height: 2),
        Text(b, style: tBold(13, c: color ?? T.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );

Widget statusPill(String st) {
  final col = statusColor(st);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(color: col.withOpacity(.14), borderRadius: BorderRadius.circular(20)),
    child: Text(st.toUpperCase(),
        style: TextStyle(color: col, fontSize: 9.5, fontWeight: FontWeight.w800)),
  );
}

InputDecoration fieldDeco(String h, IconData i) {
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none);
  return InputDecoration(
    hintText: h,
    hintStyle: const TextStyle(color: T.sub),
    prefixIcon: Icon(i, color: T.blue, size: 19),
    filled: true,
    fillColor: Colors.white.withOpacity(.7),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: border,
    enabledBorder: border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: T.blue, width: 1.4),
    ),
  );
}

// ============================================================
// ANIMATED GLORY BAR + COUNT-UP
// ============================================================
class GloryBar extends StatefulWidget {
  final num value;
  final num max;
  final Color color;
  final String? label;
  const GloryBar({super.key, required this.value, required this.max, this.color = T.blue, this.label});
  @override
  State<GloryBar> createState() => _GloryBarState();
}

class _GloryBarState extends State<GloryBar> with SingleTickerProviderStateMixin {
  late final AnimationController _shine =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.max <= 0 ? 0.0 : (widget.value / widget.max).clamp(0, 1).toDouble();
    final r = BorderRadius.circular(8);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (widget.label != null) ...[
        Text(widget.label!, style: tLabel()),
        const SizedBox(height: 6),
      ],
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: target),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (_, p, __) => LayoutBuilder(builder: (_, box) {
          final w = box.maxWidth * p;
          return Container(
            height: 12,
            decoration: BoxDecoration(color: widget.color.withOpacity(.14), borderRadius: r),
            child: ClipRRect(
              borderRadius: r,
              child: SizedBox(
                width: w,
                height: 12,
                child: Stack(children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [widget.color.withOpacity(.7), widget.color]),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _shine,
                    builder: (_, __) => Transform.translate(
                      offset: Offset(_shine.value * (w + 60) - 60, 0),
                      child: const SizedBox(
                        width: 60,
                        height: 12,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0x00FFFFFF), Color(0x88FFFFFF), Color(0x00FFFFFF)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          );
        }),
      ),
    ]);
  }
}

class CountUp extends StatelessWidget {
  final num value;
  final TextStyle style;
  final String prefix;
  const CountUp(this.value, {super.key, required this.style, this.prefix = ''});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: value.toDouble()),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text('$prefix${fmt(v)}', style: style),
      );
}

// ============================================================
// TOAST (iOS 17 style floating capsule)
// ============================================================
enum ToastType { success, error, info }

class Toast {
  static OverlayEntry? _entry;

  static void show(BuildContext context, String text, {ToastType type = ToastType.info}) {
    _entry?.remove();
    _entry = null;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    late OverlayEntry e;
    e = OverlayEntry(
      builder: (_) => _ToastView(
        text: text,
        type: type,
        onDone: () {
          if (identical(_entry, e)) {
            _entry = null;
            e.remove();
          }
        },
      ),
    );
    _entry = e;
    overlay.insert(e);
  }
}

class _ToastView extends StatefulWidget {
  final String text;
  final ToastType type;
  final VoidCallback onDone;
  const _ToastView({required this.text, required this.type, required this.onDone});
  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with SingleTickerProviderStateMixin {
  late final AnimationController _ac =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    HapticFeedback.lightImpact();
    _ac.forward();
    _timer = Timer(const Duration(milliseconds: 2400), _hide);
  }

  Future<void> _hide() async {
    if (!mounted) return;
    await _ac.reverse();
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final color = widget.type == ToastType.success
        ? T.green
        : widget.type == ToastType.error
            ? T.red
            : T.blue;
    final icon = widget.type == ToastType.success
        ? Icons.check_circle_rounded
        : widget.type == ToastType.error
            ? Icons.error_rounded
            : Icons.info_rounded;
    final curve = CurvedAnimation(parent: _ac, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
    return Positioned(
      top: top + 10,
      left: 16,
      right: 16,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: curve,
          builder: (_, child) => Opacity(
            opacity: _ac.value.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, (1 - curve.value) * -40),
              child: Transform.scale(scale: .92 + .08 * curve.value, child: child),
            ),
          ),
          child: Glass(
            radius: 28,
            sigma: 36,
            alpha: .72,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: color.withOpacity(.15), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(widget.text,
                    style: tBold(14), maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

void msg(BuildContext c, String s, {ToastType t = ToastType.info}) => Toast.show(c, s, type: t);

// ============================================================
// GLASS DIALOG / ALERT / SHEET
// ============================================================
Future<T?> showGlassDialog<T>(BuildContext context, WidgetBuilder builder, {bool dismissible = true}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: 'dismiss',
    barrierColor: Colors.black.withOpacity(.22),
    transitionDuration: const Duration(milliseconds: 340),
    pageBuilder: (ctx, _, __) => Material(
      type: MaterialType.transparency,
      child: SafeArea(child: Center(child: Builder(builder: builder))),
    ),
    transitionBuilder: (ctx, a, _, child) {
      final c = CurvedAnimation(parent: a, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: .88, end: 1.0).animate(c), child: child),
      );
    },
  );
}

class IOSAction {
  final String label;
  final VoidCallback onTap;
  final bool destructive;
  final bool bold;
  const IOSAction(this.label, this.onTap, {this.destructive = false, this.bold = false});
}

class IOSAlert extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? icon;
  final Widget? content;
  final List<IOSAction> actions;
  const IOSAlert({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.content,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 300,
        child: Glass(
          radius: 26,
          padding: EdgeInsets.zero,
          sigma: 40,
          alpha: .8,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
              child: Column(children: [
                if (icon != null) ...[icon!, const SizedBox(height: 14)],
                Text(title, textAlign: TextAlign.center, style: tBold(17)),
                if (message != null) ...[
                  const SizedBox(height: 6),
                  Text(message!, textAlign: TextAlign.center, style: tSub(13)),
                ],
                if (content != null) ...[const SizedBox(height: 12), content!],
              ]),
            ),
            if (actions.isNotEmpty) ...[
              Divider(height: 1, color: Colors.black.withOpacity(.08)),
              IntrinsicHeight(
                child: Row(children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) VerticalDivider(width: 1, color: Colors.black.withOpacity(.08)),
                    Expanded(child: _ActionBtn(actions[i])),
                  ],
                ]),
              ),
            ],
          ]),
        ),
      );
}

class _ActionBtn extends StatelessWidget {
  final IOSAction a;
  const _ActionBtn(this.a);
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: a.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Center(
            child: Text(
              a.label,
              style: TextStyle(
                fontSize: 17,
                fontWeight: a.bold ? FontWeight.w700 : FontWeight.w400,
                color: a.destructive ? T.red : T.blue,
              ),
            ),
          ),
        ),
      );
}

Future<bool> iosConfirm(
  BuildContext c, {
  required String title,
  required String message,
  String ok = 'OK',
  bool destructive = false,
}) async {
  final r = await showGlassDialog<bool>(
    c,
    (ctx) => IOSAlert(
      title: title,
      message: message,
      actions: [
        IOSAction('Cancel', () => Navigator.pop(ctx, false)),
        IOSAction(ok, () => Navigator.pop(ctx, true), destructive: destructive, bold: true),
      ],
    ),
  );
  return r == true;
}

class _SuccessMark extends StatelessWidget {
  const _SuccessMark({super.key});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 800),
        curve: Curves.elasticOut,
        builder: (_, v, __) => Transform.scale(
          scale: v,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [Color(0xFF4ADE80), T.green]),
              boxShadow: [BoxShadow(color: T.green.withOpacity(.35), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 36),
          ),
        ),
      );
}

Future<void> glassSheet(BuildContext c, String title, List<Widget> body) {
  return showModalBottomSheet<void>(
    context: c,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: Glass(
        radius: 30,
        sigma: 40,
        alpha: .82,
        padding: EdgeInsets.zero,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .82),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(color: Colors.black.withOpacity(.15), borderRadius: BorderRadius.circular(3)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 8, 6),
              child: Row(children: [
                Expanded(child: Text(title, style: tBold(18))),
                IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
              ]),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: body,
              ),
            ),
          ]),
        ),
      ),
    ),
  );
}

Future<void> deleteTeam(BuildContext c, Map t, Future<void> Function() after) async {
  final ok = await iosConfirm(
    c,
    title: 'Remove guild?',
    message: 'Remove ${t['clan_name'] ?? t['clan_id']} and stop its squad?',
    ok: 'Remove',
    destructive: true,
  );
  if (!ok) return;
  try {
    final r = await API.post('/api/team/delete', {
      'group_id': '${t['group_id'] ?? ''}',
      'clan_id': '${t['clan_id'] ?? ''}',
    });
    msg(c, r['ok'] == true ? 'Guild removed' : '${r['error'] ?? 'Failed'}',
        t: r['ok'] == true ? ToastType.success : ToastType.error);
    await after();
  } catch (e) {
    msg(c, '$e', t: ToastType.error);
  }
}

// ============================================================
// DEVELOPER CARD (animated, with Telegram contact)
// ============================================================
const kDevName = 'YUTA 複';
const kDevAge = 19;
const kDevTelegram = 'https://t.me/yuta_005';

class DeveloperCard extends StatefulWidget {
  const DeveloperCard({super.key});
  @override
  State<DeveloperCard> createState() => _DeveloperCardState();
}

class _DeveloperCardState extends State<DeveloperCard> with TickerProviderStateMixin {
  late final AnimationController _in =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);

  @override
  void dispose() {
    _in.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _openTelegram() async {
    try {
      final ok = await launchUrl(Uri.parse(kDevTelegram), mode: LaunchMode.externalApplication);
      if (!ok && mounted) msg(context, 'Could not open Telegram', t: ToastType.error);
    } catch (_) {
      if (mounted) msg(context, 'Could not open Telegram', t: ToastType.error);
    }
  }

  Widget _info(String a, Widget b) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.55),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a, style: tLabel().copyWith(fontSize: 9)),
            const SizedBox(height: 3),
            b,
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _in, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, .15), end: Offset.zero).animate(fade),
        child: Glass(
          radius: 26,
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) {
                  final g = _pulse.value;
                  return Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF64B5FF), T.blue, T.indigo],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: T.blue.withOpacity(.2 + .2 * g),
                          blurRadius: 18 + 10 * g,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Text(
                      '複',
                      style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                  );
                },
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(kDevName, style: tBold(19)),
                  const SizedBox(height: 3),
                  Text('Developer of YUTA BR GLORY', style: tSub(12)),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              _info('AGE', CountUp(kDevAge, style: tBold(14))),
              _info('ROLE', Text('Developer', style: tBold(14))),
              _info(
                'STATUS',
                Row(children: [
                  const _PulseDot(),
                  const SizedBox(width: 6),
                  Text('Active', style: tBold(14, c: T.green)),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            Press(
              onTap: _openTelegram,
              child: Container(
                height: 52,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: T.telegram,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: T.telegram.withOpacity(.3), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text('Contact on Telegram',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(child: Text('@yuta_005', style: tSub(11))),
          ]),
        ),
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 10,
        height: 10,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Stack(alignment: Alignment.center, children: [
            Container(
              width: 10 + 8 * _c.value,
              height: 10 + 8 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: T.green.withOpacity(.35 * (1 - _c.value)),
              ),
            ),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: T.green),
            ),
          ]),
        ),
      );
}

// ============================================================
// APP + GATE + SPLASH
// ============================================================
class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'YUTA BR GLORY',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: T.blue, brightness: Brightness.light),
          scaffoldBackgroundColor: T.bgBottom,
          textTheme: GoogleFonts.interTextTheme(),
          pageTransitionsTheme: const PageTransitionsTheme(builders: {
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          }),
        ),
        home: const Gate(),
      );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await API.init();
  runApp(const App());
}

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _Gate();
}

class _Gate extends State<Gate> {
  bool busy = true;
  bool ok = false;

  @override
  void initState() {
    super.initState();
    boot();
  }

  Future<void> boot() async {
    final started = DateTime.now();
    try {
      ok = (await API.get('/api/auth/me'))['ok'] == true;
    } catch (_) {}
    final left = const Duration(milliseconds: 2200) - DateTime.now().difference(started);
    if (left > Duration.zero) await Future.delayed(left);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 700),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(anim), child: child),
        ),
        child: busy
            ? const Splash(key: ValueKey('splash'))
            : ok
                ? const Home(key: ValueKey('home'))
                : Auth(key: const ValueKey('auth'), done: () => setState(() => ok = true)),
      );
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with TickerProviderStateMixin {
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final titleAnim = CurvedAnimation(parent: _intro, curve: const Interval(.45, 1, curve: Curves.easeOut));
    final subAnim = CurvedAnimation(parent: _intro, curve: const Interval(.6, 1, curve: Curves.easeOut));
    return Scaffold(
      backgroundColor: T.bgBottom,
      body: AppBackground(
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedBuilder(
              animation: Listenable.merge([_intro, _pulse]),
              builder: (_, __) {
                final scale = .5 + .5 * Curves.elasticOut.transform(_intro.value.clamp(0.0, 1.0));
                final glow = .22 + .18 * _pulse.value;
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: [BoxShadow(color: T.blue.withOpacity(glow), blurRadius: 60, spreadRadius: 4)],
                    ),
                    child: const Brand(size: 104),
                  ),
                );
              },
            ),
            const SizedBox(height: 28),
            FadeTransition(
              opacity: titleAnim,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, .4), end: Offset.zero).animate(titleAnim),
                child: Text('YUTA BR GLORY', style: tBold(24)),
              ),
            ),
            const SizedBox(height: 6),
            FadeTransition(opacity: subAnim, child: Text('Glory Command Center', style: tSub(13))),
            const SizedBox(height: 52),
            FadeTransition(
              opacity: subAnim,
              child: SizedBox(
                width: 120,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    color: T.blue,
                    backgroundColor: T.blue.withOpacity(.12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            FadeTransition(
              opacity: subAnim,
              child: Text('by $kDevName', style: tSub(11)),
            ),
          ]),
        ),
      ),
    );
  }
}

// ============================================================
// AUTH
// ============================================================
class Auth extends StatefulWidget {
  final VoidCallback done;
  const Auth({super.key, required this.done});
  @override
  State<Auth> createState() => _Auth();
}

class _Auth extends State<Auth> {
  final u = TextEditingController();
  final p = TextEditingController();
  bool reg = false;
  bool busy = false;
  bool hide = true;

  @override
  void dispose() {
    u.dispose();
    p.dispose();
    super.dispose();
  }

  Future<void> accountCreated(String name) => showGlassDialog<void>(
        context,
        (ctx) => IOSAlert(
          icon: const _SuccessMark(),
          title: 'Account created',
          message: 'Welcome to YUTA, $name. Your Glory Command Center is ready.',
          actions: [IOSAction('Continue', () => Navigator.pop(ctx), bold: true)],
        ),
      );

  Future<void> go() async {
    final name = u.text.trim();
    if (name.isEmpty || p.text.length < 4) {
      msg(context, 'Username and 4+ character password required', t: ToastType.error);
      return;
    }
    setState(() => busy = true);
    try {
      var r = await API.post(reg ? '/api/auth/register' : '/api/auth/login', {
        'username': name,
        'password': p.text,
      });
      if (r['ok'] == true) {
        if (reg) {
          if (!mounted) return;
          await accountCreated(name);
          r = await API.post('/api/auth/login', {'username': name, 'password': p.text});
        }
        if (r['ok'] == true) {
          msg(context, 'Welcome, $name', t: ToastType.success);
          widget.done();
        } else {
          msg(context, 'Account created. Please sign in.', t: ToastType.success);
        }
      } else {
        msg(context, '${r['error'] ?? 'Request failed'}', t: ToastType.error);
      }
    } catch (e) {
      msg(context, 'Connection failed', t: ToastType.error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _seg(String t, bool on, VoidCallback f) => Expanded(
        child: Press(
          onTap: f,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(vertical: 11),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
              boxShadow: on ? [BoxShadow(color: Colors.black.withOpacity(.08), blurRadius: 10, offset: const Offset(0, 3))] : null,
            ),
            child: Text(t, style: TextStyle(fontWeight: FontWeight.w700, color: on ? T.ink : T.sub)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: T.bgBottom,
        body: AppBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, child) => Opacity(
                      opacity: v,
                      child: Transform.translate(offset: Offset(0, (1 - v) * 28), child: child),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Center(child: Brand(size: 68)),
                      const SizedBox(height: 22),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Column(
                          key: ValueKey(reg),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(reg ? 'Create account' : 'Welcome back', style: tBold(30)),
                            const SizedBox(height: 6),
                            Text(reg ? 'Create your YUTA account' : 'Sign in to your Glory Command Center',
                                style: tSub(14)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Glass(
                        radius: 18,
                        padding: const EdgeInsets.all(4),
                        child: Row(children: [
                          _seg('Sign in', !reg, () => setState(() => reg = false)),
                          _seg('Create', reg, () => setState(() => reg = true)),
                        ]),
                      ),
                      const SizedBox(height: 18),
                      Glass(
                        radius: 28,
                        padding: const EdgeInsets.all(20),
                        child: Column(children: [
                          TextField(controller: u, decoration: fieldDeco('Username', Icons.person_rounded)),
                          const SizedBox(height: 12),
                          TextField(
                            controller: p,
                            obscureText: hide,
                            decoration: fieldDeco('Password', Icons.lock_rounded).copyWith(
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => hide = !hide),
                                icon: Icon(
                                  hide ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                  color: T.sub,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          GradientButton(
                            label: busy ? 'Please wait…' : (reg ? 'Create account' : 'Sign in'),
                            onTap: busy ? null : go,
                          ),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

// ============================================================
// HOME + NAV
// ============================================================
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _Home();
}

class _Home extends State<Home> {
  int tab = 0;
  Map<String, dynamic> me = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await API.get('/api/auth/me');
      if (mounted) setState(() => me = r);
    } catch (_) {}
  }

  Future<void> logout() async {
    try {
      await API.post('/api/auth/logout', {});
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const Gate()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Home', 'Accounts', 'Squads', 'Activity', 'Profile'];
    final views = <Widget>[
      Dashboard(me: me),
      const Accounts(),
      const Squads(),
      const History(),
      Profile(me: me, logout: logout, refresh: load),
    ];
    return Scaffold(
      backgroundColor: T.bgBottom,
      extendBody: true,
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 14, 6),
              child: Row(children: [
                const Brand(size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('YUTA BR GLORY', style: tBold(15)),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(labels[tab], key: ValueKey(tab), style: tSub(12)),
                    ),
                  ]),
                ),
                Press(
                  onTap: load,
                  child: Glass(
                    radius: 14,
                    padding: const EdgeInsets.all(9),
                    child: const Icon(Icons.refresh_rounded, size: 18, color: T.ink),
                  ),
                ),
              ]),
            ),
            Expanded(child: IndexedStack(index: tab, children: views)),
          ]),
        ),
      ),
      bottomNavigationBar: NavBar(index: tab, onTap: (v) => setState(() => tab = v)),
    );
  }
}

class NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const NavBar({super.key, required this.index, required this.onTap});

  static const _icons = [
    Icons.dashboard_rounded,
    Icons.devices_rounded,
    Icons.groups_rounded,
    Icons.history_rounded,
    Icons.person_rounded,
  ];
  static const _labels = ['Home', 'Accounts', 'Squads', 'Activity', 'Profile'];

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child: Glass(
          radius: 30,
          sigma: 30,
          alpha: .7,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Row(
            children: List.generate(_icons.length, (i) {
              final on = i == index;
              return Expanded(
                child: Press(
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: on ? T.blue.withOpacity(.14) : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      AnimatedScale(
                        scale: on ? 1.12 : 1,
                        duration: const Duration(milliseconds: 280),
                        child: Icon(_icons[i], color: on ? T.blue : T.sub, size: 22),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _labels[i],
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                          color: on ? T.blue : T.sub,
                        ),
                      ),
                    ]),
                  ),
                ),
              );
            }),
          ),
        ),
      );
}

// ============================================================
// DASHBOARD
// ============================================================
class Dashboard extends StatefulWidget {
  final Map<String, dynamic> me;
  const Dashboard({super.key, required this.me});
  @override
  State<Dashboard> createState() => _Dash();
}

class _Dash extends State<Dashboard> {
  Map<String, dynamic> s = {};
  Map<String, dynamic> st = {};
  List<dynamic> teams = [];
  Timer? timer;
  WebSocketChannel? socket;
  bool busy = true;

  static const _online = ['ONLINE', 'IN_MATCH', 'SEARCHING', 'IN_TEAM', 'JOINING', 'CONNECTING'];

  @override
  void initState() {
    super.initState();
    load();
    try {
      socket = WebSocketChannel.connect(Uri.parse(API.base.replaceFirst('http', 'ws') + '/ws/live'));
      socket!.stream.listen((_) => load(true), onError: (_) {}, onDone: () {});
    } catch (_) {}
    timer = Timer.periodic(const Duration(seconds: 5), (_) => load(true));
  }

  @override
  void dispose() {
    timer?.cancel();
    socket?.sink.close();
    super.dispose();
  }

  Future<void> load([bool silent = false]) async {
    if (!silent && mounted) setState(() => busy = true);
    try {
      final v = await Future.wait([API.get('/api/teams'), API.get('/api/progress')]);
      final ownTeams = list(v[0]['teams']);
      final ownBots = ownTeams.expand((x) => list(API.m(x)['bots_live'])).toList();
      final seen = <String>{};
      num weekly = 0;
      num gained = 0;
      for (final raw in ownTeams) {
        final t = API.m(raw);
        final cid = '${t['clan_id'] ?? ''}';
        if (seen.add(cid)) {
          final g = API.m(t['clan_info']);
          weekly += number(g['weekly_glory']);
          gained += number(g['weekly_gained']);
        }
      }
      final stats = <String, dynamic>{
        'real_weekly_glory': weekly,
        'real_weekly_gained': gained,
        'total_accounts': ownBots.length,
        'total_online': ownBots
            .where((b) => _online.any((x) => '${API.m(b)['status'] ?? ''}'.toUpperCase().contains(x)))
            .length,
        'total_matches': ownTeams.fold<num>(0, (p, t) => p + number(API.m(t)['matches_played'])),
        'total_active_matches': ownTeams.fold<num>(0, (p, t) => p + number(API.m(t)['active_matches'])),
      };
      if (mounted) {
        setState(() {
          s = stats;
          st = v[1];
          teams = ownTeams;
          busy = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> act(Map t, String a) async {
    try {
      final r = await API.post('/api/team/action', {
        'group_id': '${t['group_id'] ?? ''}',
        'clan_id': '${t['clan_id'] ?? ''}',
        'action': a,
      });
      if (!mounted) return;
      final ok = r['ok'] == true;
      msg(context, ok ? '${cap(a)} · ${r['affected'] ?? 0} accounts' : '${r['error'] ?? 'Failed'}',
          t: ok ? ToastType.success : ToastType.error);
      load(true);
    } catch (e) {
      if (mounted) msg(context, '$e', t: ToastType.error);
    }
  }

  Future<void> removeSquad(Map t) => deleteTeam(context, t, () => load(true));

  Widget _hero(String t, num v, Color col, {String prefix = ''}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t, style: tLabel()),
          const SizedBox(height: 4),
          CountUp(v, style: tBold(26, c: col), prefix: prefix),
        ],
      );

  Widget _metric(String t, num v, IconData i, Color col) => Glass(
        radius: 22,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: col.withOpacity(.14), borderRadius: BorderRadius.circular(10)),
              child: Icon(i, color: col, size: 18),
            ),
            CountUp(v, style: tBold(22)),
            Text(t, style: tSub(12)),
          ],
        ),
      );

  Widget _creation() {
    if (st['creating'] != true) return const SizedBox.shrink();
    final m = API.m(st['create_meta']);
    final total = number(m['total']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Glass(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${m['stage_text'] ?? 'In progress'}', style: tBold(13)),
          const SizedBox(height: 12),
          GloryBar(
            value: number(m['done']),
            max: total <= 0 ? 1 : total,
            color: T.indigo,
            label: 'CREATION ${number(m['done']).toInt()} / ${total.toInt()}',
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final weekly = number(s['real_weekly_glory']);
    final gain = number(s['real_weekly_gained']);
    return RefreshIndicator(
      color: T.blue,
      onRefresh: () => load(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, T.navPad),
        children: [
          Glass(
            radius: 28,
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('MY GUILDS · ${teams.length}', style: tLabel()),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: T.green.withOpacity(.14), borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(color: T.green, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    const Text('LIVE',
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: T.green)),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _hero('TOTAL WEEKLY GLORY', weekly, T.ink)),
                Expanded(child: _hero('WEEK GAIN', gain, T.green, prefix: '+')),
              ]),
              const SizedBox(height: 18),
              GloryBar(
                label: 'WEEK GAIN VS TOTAL',
                value: gain,
                max: weekly <= 0 ? 1 : weekly,
                color: T.green,
              ),
            ]),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 1.6,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              _metric('Accounts', number(s['total_accounts']), Icons.devices_rounded, T.blue),
              _metric('Online', number(s['total_online']), Icons.wifi_rounded, T.green),
              _metric('Matches', number(s['total_matches']), Icons.sports_esports_rounded, T.indigo),
              _metric('Active', number(s['total_active_matches']), Icons.bolt_rounded, T.orange),
            ],
          ),
          const SizedBox(height: 22),
          heading('Guild glory', 'Live guild & squad view'),
          _creation(),
          if (busy && teams.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (!busy && teams.isEmpty) emptyState('No guild squads'),
          ...groupTeamsByClan(teams).values.map(
                (g) => GuildCard(t: g.first, squads: g, act: act, remove: removeSquad),
              ),
        ],
      ),
    );
  }
}

// ============================================================
// GUILD CARD
// ============================================================
class GuildCard extends StatelessWidget {
  final Map t;
  final List<Map> squads;
  final Future<void> Function(Map, String) act;
  final Future<void> Function(Map) remove;
  const GuildCard({super.key, required this.t, required this.squads, required this.act, required this.remove});

  Widget _botRow(Map b) {
    final st = val(b, 'status', 'UNKNOWN');
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: T.blue.withOpacity(.12),
          child: Text(
            val(b, 'nickname', val(b, 'uid', 'B'))[0].toUpperCase(),
            style: const TextStyle(color: T.blue, fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(val(b, 'nickname', val(b, 'uid', 'Account')), style: tBold(13)),
            Text('Lv.${val(b, 'level', '—')} · ${fmt(b['clan_glory'] ?? b['glory'])} G', style: tSub(11)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          statusPill(st),
          const SizedBox(height: 3),
          Text('${val(b, 'active_matches', '0')} live · ${b['matches_played'] ?? 0} done', style: tSub(10)),
        ]),
      ]),
    );
  }

  Widget _squad(BuildContext c, Map s, Map g) {
    final squadBots = list(s['bots_live']);
    final sid = (s['group_id'] ?? s['clan_id'] ?? '').toString();
    final live = number(s['active_matches']);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Squad #$sid · ${s['region'] ?? 'BD'}', style: tBold(13))),
          Text(
            live > 0 ? 'IN MATCH (${live.toInt()})' : '${s['alive_bots'] ?? 0} RUNNING',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: live > 0 ? T.green : T.sub),
          ),
        ]),
        const SizedBox(height: 10),
        ...squadBots.map((x) => _botRow(API.m(x))),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: [
          chip('Restart', Icons.restart_alt_rounded, () => act(s, 'restart'), T.blue),
          chip('Pause', Icons.pause_rounded, () => act(s, 'pause'), T.ink),
          chip('Squad info', Icons.groups_rounded, () => _loadSquadInfo(c, s, g), T.indigo),
          chip('Remove', Icons.delete_outline_rounded, () => remove(s), T.red),
        ]),
      ]),
    );
  }

  void _details(BuildContext c, Map g, List bots) => glassSheet(c, 'Guild details', [
        Row(children: [
          stat('GUILD', val(g, 'clan_name', val(t, 'clan_name', 'Guild'))),
          stat('BOT GLORY', fmt(valn(t, 'group_glory', valn(g, 'bots_glory', 0)))),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          stat('WEEKLY', fmt(g['weekly_glory'])),
          stat('GAIN', '+${fmt(g['weekly_gained'])}', color: T.green),
          stat('ACTIVE', '${val(t, 'active_matches', '0')} live'),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: chip('Sync', Icons.sync_rounded, () => act(t, 'refresh'), T.blue)),
          const SizedBox(width: 8),
          Expanded(child: chip('Pause', Icons.pause_rounded, () => act(t, 'pause'), T.orange)),
          const SizedBox(width: 8),
          Expanded(child: chip('Restart', Icons.restart_alt_rounded, () => act(t, 'restart'), T.indigo)),
        ]),
        const SizedBox(height: 16),
        ...bots.map((x) => _botRow(API.m(x))),
      ]);

  Future<void> _loadSquadInfo(BuildContext c, Map squad, Map guild) async {
    final gid = (squad['group_id'] ?? '').toString();
    try {
      final d = await API.get('/api/user/squad_info?group_id=' + Uri.encodeComponent(gid));
      if (d['ok'] != true) {
        msg(c, (d['error'] ?? 'Squad info unavailable').toString(), t: ToastType.error);
        return;
      }
      _showSquadInfo(c, list(d['bots']), guild, squad);
    } catch (e) {
      msg(c, 'Squad info failed: $e', t: ToastType.error);
    }
  }

  void _showSquadInfo(BuildContext c, List bots, Map g, Map t) {
    glassSheet(c, 'Squad info', [
      ...bots.map((x) => _credCard(c, API.m(x), g)),
      const SizedBox(height: 6),
      GradientButton(
        label: 'Download squad info',
        icon: Icons.download_rounded,
        onTap: () => _download(c, bots, g, t),
      ),
    ]);
  }

  Widget _credCard(BuildContext c, Map bot, Map g) {
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            SizedBox(width: 84, child: Text(k, style: tLabel().copyWith(fontSize: 9))),
            Expanded(
              child: Text(v,
                  style: const TextStyle(fontSize: 11.5, color: T.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Press(
              onTap: () {
                Clipboard.setData(ClipboardData(text: v));
                msg(c, 'Copied');
              },
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.copy_rounded, size: 15, color: T.blue),
              ),
            ),
          ]),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(val(bot, 'nickname', val(bot, 'name', val(bot, 'uid', 'Bot'))), style: tBold(14)),
        Text('Lv.${val(bot, 'level', '—')} · ${val(bot, 'region', val(g, 'region', 'BD'))}', style: tSub(11)),
        const Divider(height: 16),
        row('ACCOUNT ID', aidOf(bot)),
        row('UID', uidOf(bot)),
        row('PASSWORD', passOf(bot)),
        row('JWT TOKEN', tokOf(bot)),
      ]),
    );
  }

  Future<void> _download(BuildContext c, List bots, Map g, Map t) async {
    final lines = <String>[
      'YUTA BR GLORY SQUAD INFO',
      'Guild: ${val(g, 'clan_name', val(t, 'clan_id', 'Guild'))}',
      '',
    ];
    for (var i = 0; i < bots.length; i++) {
      final bot = API.m(bots[i]);
      lines.add('BOT ${i + 1}: ${val(bot, 'nickname', val(bot, 'uid', 'Account'))}');
      lines.add('ACCOUNT ID: ${aidOf(bot)}');
      lines.add('UID: ${uidOf(bot)}');
      lines.add('PASSWORD: ${passOf(bot)}');
      lines.add('JWT TOKEN: ${tokOf(bot)}');
      lines.add('');
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/yuta_squad_info.txt');
    await file.writeAsString(lines.join('\n'));
    await Share.shareXFiles([XFile(file.path)], text: 'YUTA BR GLORY Squad Info');
  }

  @override
  Widget build(BuildContext c) {
    final g = API.m(t['clan_info']);
    final total = number(g['total_glory']);
    final weekly = number(g['weekly_glory']);
    final base = number(g['initial_weekly_glory']);
    final gain = number(g['weekly_gained']);
    final live = squads.fold<num>(0, (v, s) => v + number(s['active_matches']));
    final bots = squads.expand((s) => list(s['bots_live'])).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Glass(
        radius: 26,
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [T.blue, T.indigo]),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.shield_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(val(g, 'clan_name', val(t, 'clan_name', 'Guild')),
                    style: tBold(16), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  'ID ${val(g, 'clan_id', val(t, 'clan_id', '—'))} · ${val(g, 'region', val(t, 'region', 'BD'))} · ${squads.length} squads',
                  style: tSub(11),
                ),
              ]),
            ),
            Press(
              onTap: () => _details(c, g, bots),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: T.blue.withOpacity(.1), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.info_outline_rounded, color: T.blue, size: 18),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Text('CLAN TOTAL GLORY', style: tLabel()),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: T.blue.withOpacity(.12), borderRadius: BorderRadius.circular(20)),
              child: Text('${live.toInt()} LIVE MATCHES',
                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: T.blue)),
            ),
          ]),
          const SizedBox(height: 4),
          CountUp(total, style: tBold(30)),
          const SizedBox(height: 14),
          Row(children: [
            stat('BASE', fmt(base)),
            stat('WEEKLY', fmt(weekly)),
            stat('GAIN', '+${fmt(gain)}', color: T.green),
          ]),
          const SizedBox(height: 12),
          GloryBar(
            label: 'BASE → WEEKLY',
            value: weekly,
            max: weekly > base ? weekly : (base <= 0 ? 1 : base),
            color: T.blue,
          ),
          const SizedBox(height: 14),
          Row(children: [
            stat('MEMBERS', '${g['member_count'] ?? 0}/${g['capacity'] ?? 0}'),
            stat('CAPTAIN', '${g['captain_uid'] ?? '—'}'),
            stat('BOT GLORY', fmt(squads.fold<num>(0, (v, s) => v + number(s['group_glory'])))),
          ]),
          const SizedBox(height: 16),
          Text('SQUADS · ${squads.length} · ${bots.length} BOTS', style: tLabel()),
          const SizedBox(height: 8),
          ...squads.map((s) => _squad(c, s, g)),
        ]),
      ),
    );
  }
}

// ============================================================
// ACCOUNTS
// ============================================================
class Accounts extends StatefulWidget {
  const Accounts({super.key});
  @override
  State<Accounts> createState() => _Accounts();
}

class _Accounts extends State<Accounts> {
  List<Map<String, dynamic>> a = [];
  bool busy = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await API.get('/api/teams');
      final own = <Map<String, dynamic>>[];
      for (final raw in list(r['teams'])) {
        final team = API.m(raw);
        for (final bot in list(team['bots_live'])) {
          final b = API.m(bot);
          own.add({
            ...b,
            'group_id': team['group_id'],
            'clan_id': team['clan_id'],
            'region': team['region'],
          });
        }
      }
      if (mounted) {
        setState(() {
          a = own;
          busy = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> act(String p, Map m) async {
    try {
      final r = await API.post(p, {
        'uid': '${m['uid'] ?? m['account_id'] ?? ''}',
        'auth_uid': '${m['auth_uid'] ?? ''}',
      });
      if (!mounted) return;
      final err = r['error'];
      msg(context, '${err ?? r['status'] ?? 'Request sent'}', t: err == null ? ToastType.success : ToastType.error);
      load();
    } catch (e) {
      if (mounted) msg(context, '$e', t: ToastType.error);
    }
  }

  Future<void> removeAcc(Map m) async {
    final ok = await iosConfirm(
      context,
      title: 'Remove account?',
      message: 'This removes ${m['nickname'] ?? m['uid']} from your squads.',
      ok: 'Remove',
      destructive: true,
    );
    if (ok) await act('/api/account/delete', m);
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: T.blue,
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, T.navPad),
          children: [
            heading('Accounts', 'Manage connected game accounts'),
            if (busy) const LinearProgressIndicator(minHeight: 2, color: T.blue),
            if (!busy && a.isEmpty) emptyState('No accounts connected'),
            ...a.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Glass(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: T.blue.withOpacity(.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.phone_iphone_rounded, color: T.blue, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${m['nickname'] ?? m['name'] ?? m['uid'] ?? 'Account'}', style: tBold(15)),
                          Text('UID ${m['uid'] ?? m['account_id'] ?? '—'} · ${m['active_matches'] ?? 0} active match',
                              style: tSub(11)),
                        ]),
                      ),
                      statusPill('${m['status'] ?? 'UNKNOWN'}'),
                    ]),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      chip('Pause', Icons.pause_rounded, () => act('/api/account/pause', m), T.orange),
                      chip('Refresh', Icons.sync_rounded, () => act('/api/account/refresh', m), T.blue),
                      chip('Restart', Icons.restart_alt_rounded, () => act('/api/account/restart', m), T.indigo),
                      chip('Remove', Icons.delete_outline_rounded, () => removeAcc(m), T.red),
                    ]),
                  ]),
                ),
              ),
            ),
          ],
        ),
      );
}

// ============================================================
// SQUADS (launch + progress)
// ============================================================
class Squads extends StatefulWidget {
  const Squads({super.key});
  @override
  State<Squads> createState() => _Squads();
}

class _Squads extends State<Squads> {
  final id = TextEditingController();
  String region = 'BD';
  int count = 4;
  bool busy = false;
  List<dynamic> teams = [];
  Map<String, dynamic> progress = {};
  Timer? pt;

  @override
  void initState() {
    super.initState();
    load();
    pt = Timer.periodic(const Duration(seconds: 1), (_) async {
      try {
        final r = await API.get('/api/progress');
        if (mounted) setState(() => progress = r);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    pt?.cancel();
    id.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final r = await API.get('/api/teams');
      if (mounted) setState(() => teams = list(r['teams'] ?? r['squads']));
    } catch (_) {}
  }

  void _toastErr(String s) {
    if (mounted) msg(context, s, t: ToastType.error);
  }

  Future<void> launch() async {
    final clan = id.text.trim();
    if (clan.isEmpty) {
      _toastErr('Guild ID required');
      return;
    }
    setState(() => busy = true);
    final started = DateTime.now();
    try {
      final resp = await API.post('/api/user/start_guild', {
        'clan_id': clan,
        'region': region,
        'count': count,
      });
      if (resp['ok'] != true) {
        _toastErr((resp['error'] ?? 'Backend rejected squad creation').toString());
        return;
      }
      if (mounted) {
        setState(() => progress = {
              'creating': true,
              'create_meta': {
                'clan_id': clan,
                'total': count,
                'done': 0,
                'stage_text': 'Request accepted · waiting for account generator',
              },
            });
      }
      var sawRunning = false;
      var success = false;
      var failure = '';
      for (var attempt = 0; attempt < 150; attempt++) {
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted) return;
        try {
          final pr = await API.get('/api/progress');
          final meta = API.m(pr['create_meta']);
          final same = (meta['clan_id'] ?? '').toString() == clan;
          if (same && pr['creating'] == true) sawRunning = true;
          if (same) setState(() => progress = pr);

          final tr = await API.get('/api/teams');
          final cutoff = started.millisecondsSinceEpoch / 1000 - 3;
          final matching = list(tr['teams'])
              .map((e) => API.m(e))
              .where((e) => (e['clan_id'] ?? '').toString() == clan && number(e['created_at']) >= cutoff)
              .toList();
          final accountCount = matching.fold<int>(0, (v, e) => v + list(e['accounts']).length);
          if (accountCount >= count) {
            success = true;
            break;
          }
          final stage = (meta['stage_text'] ?? '').toString();
          if (same && stage.toUpperCase().contains('[ERR]') && pr['creating'] != true) {
            failure = stage;
            break;
          }
          if (same && sawRunning && pr['creating'] != true && attempt > 3 && accountCount == 0) {
            failure = stage.isEmpty ? 'Account generator stopped without saving any accounts' : stage;
            break;
          }
        } catch (_) {}
      }
      if (success) {
        id.clear();
        await load();
        if (mounted) msg(context, 'Squad created · $count real accounts', t: ToastType.success);
      } else {
        _toastErr(failure.isNotEmpty
            ? 'Account creation failed: $failure'
            : 'Creation timed out. No success was assumed.');
      }
    } catch (e) {
      _toastErr('Launch request failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> removeGuild(Map m) => deleteTeam(context, m, load);

  @override
  Widget build(BuildContext c) {
    final meta = API.m(progress['create_meta']);
    final total = number(meta['total']);
    final done = number(meta['done']);
    final creating = progress['creating'] == true;
    return RefreshIndicator(
      color: T.blue,
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, T.navPad),
        children: [
          heading('Guild squads', 'Launch and monitor your squads'),
          if (creating || progress['create_meta'] != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Glass(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.auto_awesome_rounded, color: T.indigo, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${meta['stage_text'] ?? (creating ? 'Preparing squad…' : 'Idle')}',
                        style: tBold(13),
                      ),
                    ),
                    if (creating)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ]),
                  const SizedBox(height: 14),
                  GloryBar(
                    value: done,
                    max: total <= 0 ? 1 : total,
                    color: T.indigo,
                    label: 'ACCOUNTS CREATED ${done.toInt()} / ${total.toInt()}',
                  ),
                ]),
              ),
            ),
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Launch a squad', style: tBold(16)),
              const SizedBox(height: 12),
              TextField(controller: id, decoration: fieldDeco('Guild / Clan ID', Icons.shield_rounded)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: region,
                    decoration: fieldDeco('Region', Icons.public_rounded),
                    items: ['BD', 'IND', 'BR', 'US', 'SAC', 'NA', 'EU', 'ME']
                        .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                        .toList(),
                    onChanged: (x) => setState(() => region = x ?? 'BD'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: count,
                    decoration: fieldDeco('Accounts', Icons.groups_rounded),
                    items: [1, 2, 3, 4]
                        .map((x) => DropdownMenuItem(value: x, child: Text('$x')))
                        .toList(),
                    onChanged: (x) => setState(() => count = x ?? 4),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              GradientButton(
                label: busy ? 'Starting…' : 'Launch squad',
                icon: busy ? null : Icons.rocket_launch_rounded,
                onTap: busy ? null : launch,
              ),
            ]),
          ),
          const SizedBox(height: 22),
          Text('CONNECTED SQUADS', style: tLabel()),
          const SizedBox(height: 10),
          ...teams.map((x) {
            final m = API.m(x);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Glass(
                child: Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [T.blue, T.indigo]),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.groups_rounded, color: Colors.white, size: 21),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${m['clan_name'] ?? 'Guild'}', style: tBold(15)),
                      Text('ID ${m['clan_id'] ?? '—'} · ${m['region'] ?? 'BD'} · ${list(m['accounts']).length} accounts',
                          style: tSub(11)),
                    ]),
                  ),
                  Text(fmt(m['weekly_glory'] ?? m['total_glory']), style: tBold(15, c: T.blue)),
                  const SizedBox(width: 6),
                  Press(
                    onTap: () => removeGuild(m),
                    child: const Icon(Icons.delete_outline_rounded, color: T.red),
                  ),
                ]),
              ),
            );
          }),
          if (teams.isEmpty) emptyState('No connected squads yet'),
        ],
      ),
    );
  }
}

// ============================================================
// ACTIVITY
// ============================================================
class History extends StatefulWidget {
  const History({super.key});
  @override
  State<History> createState() => _History();
}

class _History extends State<History> {
  List<dynamic> h = [];
  List<dynamic> n = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await Future.wait([API.get('/api/user/history'), API.get('/api/notices')]);
      if (mounted) {
        setState(() {
          h = list(r[0]['history']);
          n = list(r[1]['notices']);
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: T.blue,
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, T.navPad),
          children: [
            heading('Activity', 'Guild history & announcements'),
            Text('NOTICES', style: tLabel()),
            const SizedBox(height: 8),
            if (n.isEmpty) emptyState('No notices'),
            ...n.map((x) {
              final m = API.m(x);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Glass(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${m['title'] ?? 'Announcement'}', style: tBold(14)),
                    const SizedBox(height: 4),
                    Text('${m['message'] ?? m['content'] ?? ''}', style: tSub(12)),
                  ]),
                ),
              );
            }),
            const SizedBox(height: 14),
            Text('GUILD HISTORY', style: tLabel()),
            const SizedBox(height: 8),
            if (h.isEmpty) emptyState('No history yet'),
            ...h.map((x) {
              final m = API.m(x);
              final date = DateTime.fromMillisecondsSinceEpoch((number(m['at']) * 1000).round());
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Glass(
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: T.indigo.withOpacity(.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(Icons.history_rounded, color: T.indigo, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Guild ${m['clan_id'] ?? m['guild_id'] ?? ''}', style: tBold(14)),
                        Text('${m['count'] ?? 0} accounts · ${m['region'] ?? 'BD'}', style: tSub(11)),
                      ]),
                    ),
                    Text(DateFormat('dd MMM yy').format(date), style: tSub(11)),
                  ]),
                ),
              );
            }),
          ],
        ),
      );
}

// ============================================================
// PROFILE
// ============================================================
class Profile extends StatefulWidget {
  final Map<String, dynamic> me;
  final VoidCallback logout;
  final Future<void> Function() refresh;
  const Profile({super.key, required this.me, required this.logout, required this.refresh});
  @override
  State<Profile> createState() => _Profile();
}

class _Profile extends State<Profile> {
  final code = TextEditingController();
  final old = TextEditingController();
  final next = TextEditingController();

  @override
  void dispose() {
    code.dispose();
    old.dispose();
    next.dispose();
    super.dispose();
  }

  Future<void> redeem() async {
    try {
      final r = await API.post('/api/user/redeem', {'code': code.text.trim()});
      if (!mounted) return;
      if (r['ok'] == true) {
        msg(context, 'Credits added: ${r['credits_added']}', t: ToastType.success);
        code.clear();
        await widget.refresh();
      } else {
        msg(context, '${r['error'] ?? 'Failed'}', t: ToastType.error);
      }
    } catch (e) {
      if (mounted) msg(context, '$e', t: ToastType.error);
    }
  }

  Future<void> password() async {
    try {
      final r = await API.post('/api/user/change_password', {
        'old_password': old.text,
        'new_password': next.text,
      });
      if (!mounted) return;
      final ok = r['ok'] == true;
      msg(context, ok ? 'Password updated' : '${r['error'] ?? 'Failed'}',
          t: ok ? ToastType.success : ToastType.error);
      if (ok) {
        old.clear();
        next.clear();
      }
    } catch (e) {
      if (mounted) msg(context, '$e', t: ToastType.error);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, T.navPad),
        children: [
          Glass(
            radius: 28,
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              const Brand(size: 58),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${widget.me['username'] ?? 'YUTA User'}', style: tBold(18)),
                  Text('Glory operator', style: tSub(12)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('CREDITS', style: tLabel()),
                CountUp(number(widget.me['credits']), style: tBold(20, c: T.blue)),
              ]),
            ]),
          ),
          const SizedBox(height: 22),
          heading('Developer', 'Who built this app'),
          const DeveloperCard(),
          const SizedBox(height: 22),
          heading('Redeem coupon', 'Add credits to your account'),
          Glass(
            child: Column(children: [
              TextField(controller: code, decoration: fieldDeco('Coupon code', Icons.confirmation_number_rounded)),
              const SizedBox(height: 12),
              GradientButton(label: 'Redeem', onTap: redeem),
            ]),
          ),
          const SizedBox(height: 22),
          heading('Security', 'Change password'),
          Glass(
            child: Column(children: [
              TextField(
                controller: old,
                obscureText: true,
                decoration: fieldDeco('Current password', Icons.lock_rounded),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: next,
                obscureText: true,
                decoration: fieldDeco('New password', Icons.lock_reset_rounded),
              ),
              const SizedBox(height: 12),
              GradientButton(label: 'Update password', onTap: password),
            ]),
          ),
          const SizedBox(height: 22),
          Glass(
            child: Row(children: [
              const Brand(size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('YUTA BR GLORY', style: tBold(14)),
                  Text(API.base, style: tSub(11)),
                  Text('Version 1.0.0', style: tSub(11)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Press(
            onTap: widget.logout,
            child: Glass(
              radius: 20,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout_rounded, color: T.red, size: 18),
                  SizedBox(width: 8),
                  Text('Sign out', style: TextStyle(color: T.red, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      );
}
