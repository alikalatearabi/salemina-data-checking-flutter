import 'dart:convert';

import 'package:barcode_scan2/barcode_scan2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:salemina_data/classes/product.dart';
import 'package:salemina_data/constants.dart';
import 'package:salemina_data/screens/product/product_form_page.dart';
import 'package:salemina_data/screens/profile/ProfilePage.dart';
import 'package:salemina_data/services/api.dart';
import 'package:salemina_data/services/profile_service.dart';
import 'package:salemina_data/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> with SingleTickerProviderStateMixin {
  final _barcode = TextEditingController();
  late final _laser = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  String _username = '';
  int? _count;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _laser.value = .5;
    } else if (!_laser.isAnimating) {
      _laser.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _laser.dispose();
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('username') ?? '';
    if (!mounted) return;
    setState(() => _username = name);
    final stats = await fetchProfileData(name);
    final main = stats['Main_data_status'];
    if (!mounted || main is! Map) return;
    setState(() => _count = main.values.fold<int>(0, (sum, v) => sum + (v as num).toInt()));
  }

  Future<void> _scan() async {
    try {
      final scanned = (await BarcodeScanner.scan()).rawContent;
      if (scanned.isNotEmpty) await _open(scanned);
    } catch (_) {
      if (mounted) toast(ScaffoldMessenger.of(context), 'دوربین باز نشد. دسترسی دوربین را بررسی کنید.');
    }
  }

  Future<void> _open(String input) async {
    final code = toEnglishDigits(input).trim();
    final messenger = ScaffoldMessenger.of(context);
    if (!RegExp(r'^\d{8,14}$').hasMatch(code)) {
      toast(messenger, 'بارکد باید ۸ تا ۱۴ رقم باشد');
      return;
    }
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final response = await api.get(Uri.parse('$baseUrl/api/product/$code'));
      if (!mounted) return;
      if (response.statusCode == 200) {
        _barcode.clear();
        final body = utf8.decode(response.bodyBytes);
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductFormPage(
              barcode: code,
              product: body.isEmpty ? null : Product.fromJson(jsonDecode(body)),
            ),
          ),
        );
        _load();
      } else if (response.statusCode == 400) {
        toast(messenger, 'این محصول قبلاً بررسی و تأیید شده است', ok: true);
      } else if (response.statusCode != 401) {
        toast(messenger, 'سرور جواب نداد. دوباره امتحان کنید.');
      }
    } catch (_) {
      toast(messenger, 'به سرور وصل نشد. اینترنت را بررسی کنید.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: pine,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    const DotMark(size: 36, color: mint),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('سلام $_username',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => ProfilePage(username: _username))),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .12),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.bar_chart_rounded, color: mint, size: 20),
                      label: Text(_count == null || _count == 0 ? 'آمار من' : '$_count محصول',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              Expanded(child: _viewfinder()),
              _manualEntry(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _viewfinder() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Semantics(
              button: true,
              label: 'اسکن بارکد',
              child: GestureDetector(
                onTap: _scan,
                child: AspectRatio(
                  aspectRatio: 1.15,
                  child: CustomPaint(
                    foregroundPainter: _CornerPainter(),
                    child: Padding(
                      padding: const EdgeInsets.all(36),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const BarcodeBars(code: '6260100320014', color: Colors.white, height: 120),
                          if (_loading)
                            const CircularProgressIndicator(color: mint, strokeWidth: 6)
                          else
                            AnimatedBuilder(
                              animation: _laser,
                              builder: (_, __) => Align(
                                alignment: Alignment(0, _laser.value * 1.5 - .75),
                                child: Container(
                                  height: 3,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFF5A4E),
                                    boxShadow: [
                                      BoxShadow(color: Color(0xCCFF5A4E), blurRadius: 18, spreadRadius: 3)
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text('بزنید و بارکد را اسکن کنید',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _manualEntry() {
    return Container(
      decoration: const BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: TextField(
        controller: _barcode,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.search,
        onSubmitted: _open,
        decoration: InputDecoration(
          hintText: 'یا شماره‌ی بارکد را بنویسید',
          suffixIcon: Padding(
            padding: const EdgeInsets.all(6),
            child: IconButton.filled(
              tooltip: 'جستجو',
              style: IconButton.styleFrom(backgroundColor: leaf, foregroundColor: Colors.white),
              onPressed: () => _open(_barcode.text),
              icon: const Icon(Icons.search_rounded),
            ),
          ),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    const arm = 44.0, r = 24.0;
    final path = Path()
      ..moveTo(0, arm)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(arm, 0);
    for (var i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(i.isOdd ? size.width : 0, i > 1 ? size.height : 0);
      canvas.scale(i.isOdd ? -1 : 1, i > 1 ? -1 : 1);
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}
