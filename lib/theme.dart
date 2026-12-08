import 'package:flutter/material.dart';

const ink = Color(0xff171819);
const paper = Color(0xfff5f2eb);
const teamRed = Color(0xffb32232);
const muted = Color(0xff625c55);

ThemeData circuitTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: teamRed,
    primary: teamRed,
    surface: paper,
    onSurface: ink,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontWeight: FontWeight.w900,
        letterSpacing: -1.5,
        height: 1.06,
      ),
      headlineMedium: TextStyle(
        fontWeight: FontWeight.w900,
        letterSpacing: -.9,
      ),
      titleLarge: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.45),
      titleMedium: TextStyle(fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

class RaceHero extends StatelessWidget {
  const RaceHero({
    super.key,
    required this.tag,
    required this.title,
    required this.detail,
  });
  final String tag, title, detail;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: ColoredBox(
      color: ink,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _CircuitPainter())),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 23, 26, 25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tag,
                  style: const TextStyle(
                    color: Color(0xffff8b96),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineLarge!
                      .copyWith(color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  detail,
                  style: const TextStyle(color: Color(0xffded8cf), height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _CircuitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * .61, h * 1.08)
      ..lineTo(w * .78, h * .87)
      ..quadraticBezierTo(w * .94, h * .72, w * .86, h * .60)
      ..lineTo(w * .69, h * .43)
      ..quadraticBezierTo(w * .62, h * .36, w * .75, h * .20)
      ..lineTo(w * .84, h * .06)
      ..quadraticBezierTo(w * .91, h * -.02, w * 1.08, h * .12);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff54282e)
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xff76303b)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: padding, child: child),
  );
}

void tell(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
