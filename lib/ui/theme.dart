import 'dart:math' as math;

import 'package:flutter/material.dart';

const pine = Color(0xFF0C3B32);
const leaf = Color(0xFF127A58);
const mint = Color(0xFF7FE0B6);
const mist = Color(0xFFEDF2EF);
const ink = Color(0xFF16231F);
const soft = Color(0xFF64736D);

/// The three colours printed on the IFDA nutrition label.
const labelGreen = Color(0xFF23934B);
const labelOrange = Color(0xFFEE8220);
const labelRed = Color(0xFFD7352F);

final appTheme = ThemeData(
  fontFamily: 'Yekan',
  scaffoldBackgroundColor: mist,
  colorScheme: ColorScheme.fromSeed(seedColor: leaf, primary: leaf, surface: Colors.white),
  textTheme: const TextTheme().apply(bodyColor: ink, displayColor: ink),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: mist,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    hintStyle: const TextStyle(color: soft),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: leaf, width: 2),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontFamily: 'Yekan', fontSize: 17, fontWeight: FontWeight.w800),
    ),
  ),
);

void toast(ScaffoldMessengerState messenger, String message, {bool ok = false}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ok ? labelGreen : labelRed,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Text(message, style: const TextStyle(fontWeight: FontWeight.w700)),
    ));
}

/// Salemina's mark: five columns of dots that swell towards one side.
class DotMark extends StatelessWidget {
  final double size;
  final Color color;

  const DotMark({super.key, this.size = 56, this.color = Colors.white});

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _DotPainter(color));
}

class _DotPainter extends CustomPainter {
  final Color color;
  _DotPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final step = size.width / 5;
    const columns = [1, 3, 5, 3, 1];
    const radii = [.26, .32, .38, .43, .48];
    for (var x = 0; x < 5; x++) {
      for (var i = 0; i < columns[x]; i++) {
        final y = size.height / 2 + (i - (columns[x] - 1) / 2) * step;
        canvas.drawCircle(Offset(step * (x + .5), y), step * radii[x], paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.color != color;
}

/// Bars derived from the digits, so each product gets its own stripe pattern.
class BarcodeBars extends StatelessWidget {
  final String code;
  final Color color;
  final double height;

  const BarcodeBars({super.key, required this.code, this.color = ink, this.height = 48});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: height,
        child: CustomPaint(painter: _BarPainter(code, color)),
      );
}

class _BarPainter extends CustomPainter {
  final String code;
  final Color color;
  _BarPainter(this.code, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final widths = <double>[];
    for (final unit in code.codeUnits) {
      final d = unit % 10;
      widths.addAll([1 + (d % 3).toDouble(), 1, 1 + (d ~/ 3 % 3).toDouble(), 1 + (d % 2).toDouble()]);
    }
    final scale = size.width / math.max(1, widths.fold<double>(0, (a, b) => a + b));
    final paint = Paint()..color = color;
    var x = 0.0;
    for (var i = 0; i < widths.length; i++) {
      if (i.isEven) canvas.drawRect(Rect.fromLTWH(x, 0, widths[i] * scale, size.height), paint);
      x += widths[i] * scale;
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.code != code || old.color != color;
}
