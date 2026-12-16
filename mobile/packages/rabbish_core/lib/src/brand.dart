import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// The Rabbish mark: a gear, same geometry as admin-dashboard/public/logo.svg. `turn` rotates it (0–1).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56, this.turn = 0, this.background = RC.ink800, this.color = RC.accentBright});
  final double size;
  final double turn;
  final Color? background;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: background == null ? null : BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * .24)),
        child: Transform.rotate(angle: turn * 2 * math.pi, child: CustomPaint(painter: GearPainter(color))),
      );
}

class GearPainter extends CustomPainter {
  const GearPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64;
    final c = Offset(size.width / 2, size.height / 2);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, 14 * s, line);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * 14 * s, c + d * 22 * s, line);
    }
    canvas.drawCircle(c, 5 * s, Paint()..color = color);
  }

  @override
  bool shouldRepaint(GearPainter old) => old.color != color;
}

/// First frame after the native launch screen: same background, the gear turning while the session is restored.
class BrandSplash extends StatefulWidget {
  const BrandSplash({super.key});
  @override
  State<BrandSplash> createState() => _BrandSplashState();
}

class _BrandSplashState extends State<BrandSplash> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: RC.ink800,
        body: Center(child: AnimatedBuilder(animation: _c, builder: (_, __) => BrandMark(size: 108, turn: _c.value, background: null))),
      );
}

/// Large quiet gears behind the dark header of the sign-in screens.
class GearBackdrop extends StatelessWidget {
  const GearBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Stack(children: [
          const PositionedDirectional(end: -90, top: -50, child: SizedBox(width: 300, height: 300, child: CustomPaint(painter: GearPainter(Color(0x0FFFFFFF))))),
          const PositionedDirectional(end: 130, top: 150, child: SizedBox(width: 130, height: 130, child: CustomPaint(painter: GearPainter(Color(0x14E2611D))))),
          child,
        ]),
      );
}

/// Google's "G", drawn so no image asset is needed.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: const CustomPaint(painter: _GooglePainter()));
}

class _GooglePainter extends CustomPainter {
  const _GooglePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .2;
    final rect = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    void arc(double from, double sweep, Color c) => canvas.drawArc(rect, from * math.pi / 180, sweep * math.pi / 180, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = c);
    arc(-42, -104, const Color(0xFFEA4335));
    arc(-146, -68, const Color(0xFFFBBC05));
    arc(146, -102, const Color(0xFF34A853));
    arc(44, -44, const Color(0xFF4285F4));
    canvas.drawRect(Rect.fromLTWH(size.width * .5, size.height * .5 - w / 2, size.width * .5, w), Paint()..color = const Color(0xFF4285F4));
  }

  @override
  bool shouldRepaint(_) => false;
}

/// White Google button as in Google's branding guidelines.
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.label, required this.onPressed, this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(backgroundColor: Colors.white, minimumSize: const Size.fromHeight(54), side: const BorderSide(color: RC.lineStrong)),
        child: busy
            ? const ButtonSpinner(color: RC.ink700)
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const GoogleLogo(),
                const SizedBox(width: 12),
                Flexible(child: Text(label, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: RC.text1))),
              ]),
      );
}

class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key, this.color = Colors.white});
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: color));
}
