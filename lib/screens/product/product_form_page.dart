import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:salemina_data/classes/product.dart';
import 'package:salemina_data/constants.dart';
import 'package:salemina_data/services/api.dart';
import 'package:salemina_data/services/product_service.dart';
import 'package:salemina_data/ui/theme.dart';
import 'package:salemina_data/ui/traffic_light.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One of the three photos of a product.
class _Photo {
  final String title, endpoint, bucket, sample;
  String saved;
  File? file;
  bool uploading = false;

  _Photo(this.title, this.endpoint, this.bucket, this.sample, String? saved) : saved = saved ?? '';

  String get url =>
      saved.startsWith('http') ? saved : '$baseUrl/api/product/image/$bucket/${Uri.encodeComponent(saved)}';
}

/// Adds a new product ([product] is null) or reviews one that already exists.
class ProductFormPage extends StatefulWidget {
  final String barcode;
  final Product? product;

  const ProductFormPage({super.key, required this.barcode, this.product});

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  late final Product? p = widget.product;

  late final _front =
      _Photo('عکس محصول', '/api/product/image/main', 'mainpic', 'assets/mainpicture.jpg', p?.pictureNew);
  late final _label = _Photo(
      'عکس برچسب رنگی', '/api/product/image', 'images', 'assets/maininfopicture.jpg', p?.pictureMainInfo);
  late final _table = _Photo('عکس جدول ارزش غذایی', '/api/product/image/extra', 'extrapic',
      'assets/extrainfopicture1.jpg', p?.pictureExtraInfo);

  late final Map<String, TextEditingController> _c = {
    for (final e in <String, String?>{
      'product_name': p?.productName,
      'brand': p?.brand,
      'per': p?.per,
      'calorie': p?.calorie,
      'sugar': p?.sugar,
      'fat': p?.fat,
      'salt': p?.salt,
      'trans_fatty_acids': p?.transFattyAcids,
      'per_ext': p?.perExt,
      'calorie_ext': p?.calorieExt,
      'total_fat': p?.totalFat,
      'saturated_fat': p?.saturatedFat,
      'unsaturated_fat': p?.unsaturatedFat,
      'trans_fat': p?.transFat,
      'protein': p?.protein,
      'carbohydrate': p?.carbohydrate,
      'sugar_ext': p?.sugarExt,
      'fiber': p?.fiber,
      'salt_ext': p?.saltExt,
      'sodium': p?.sodium,
      'cholesterol': p?.cholesterol,
    }.entries)
      e.key: TextEditingController(text: e.value ?? ''),
  };

  /// Compared on submit to tell "confirmed as is" from "corrected".
  static const _checked = [
    'product_name',
    'brand',
    'per',
    'calorie',
    'sugar',
    'fat',
    'salt',
    'trans_fatty_acids'
  ];
  late final _initial = {for (final k in _checked) k: _c[k]!.text};

  /// Server values: 0 liquid, 1 solid.
  late String _matter = p?.stateOfMatter ?? '';

  int _step = 0;
  bool _busy = false;
  bool _mainDone = false;
  bool _extraDone = false;

  /// Typed or photographed something that is not saved yet.
  bool _dirty = false;
  String _username = '';

  bool get _isNew => p == null;

  @override
  void initState() {
    super.initState();
    _initial; // capture before the user types
    for (final c in _c.values) {
      final start = c.text;
      c.addListener(() {
        if (!_dirty && c.text != start) setState(() => _dirty = true);
      });
    }
    SharedPreferences.getInstance().then((prefs) => _username = prefs.getString('username') ?? '');
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _payload({required bool extra}) {
    final changed = _checked.any((k) => _c[k]!.text != _initial[k]);
    return {
      for (final e in _c.entries) e.key: e.value.text,
      'Main_data_status': _isNew ? '7' : (changed ? '3' : '11'),
      'Extra_data_status': extra ? '7' : (p?.extraDataStatus ?? ''),
      'importer': _username,
      'monitor': p?.monitor ?? '',
      'cluster': p?.cluster ?? '',
      'child_cluster': p?.childCluster ?? '',
      'picture_old': p?.pictureOld ?? '',
      'picture_new': _front.saved,
      'picture_main_info': _label.saved,
      'picture_extra_info': _table.saved,
      'product_description': p?.productDescription ?? '',
      'barcode': widget.barcode,
      'state_of_matter': _matter,
      'cal_fat': p?.calFat ?? '',
    };
  }

  String? _missing({required bool extra}) {
    if ([_front, _label, _table].any((photo) => photo.uploading)) return 'صبر کنید تا آپلود عکس تمام شود';
    if (extra) {
      if (_isNew && !_mainDone) return 'اول مرحله‌ی «برچسب رنگی» را ثبت کنید';
      return _table.saved.isEmpty ? 'عکس جدول ارزش غذایی را بگذارید' : null;
    }
    if (_front.saved.isEmpty || _label.saved.isEmpty) return 'هر دو عکس را بگذارید';
    if (_matter != '0' && _matter != '1') return 'خوراکی است یا نوشیدنی؟';
    const required = ['per', 'calorie', 'sugar', 'fat', 'salt', 'trans_fatty_acids'];
    if (required.any((k) => parseNumber(_c[k]!.text) == null)) return 'همه‌ی عددهای برچسب را وارد کنید';
    return null;
  }

  Future<void> _submit({required bool extra}) async {
    final messenger = ScaffoldMessenger.of(context);
    final problem = _missing(extra: extra);
    if (problem != null) return toast(messenger, problem);
    if (!_isNew && !await _confirm()) return;

    setState(() => _busy = true);
    try {
      final create = _isNew && !extra;
      final url = Uri.parse('$baseUrl/api/product${create ? '' : '/${widget.barcode}'}');
      final headers = {'Content-Type': 'application/json'};
      final body = jsonEncode(_payload(extra: extra));
      final response = create
          ? await api.post(url, headers: headers, body: body)
          : await api.put(url, headers: headers, body: body);
      if (!mounted) return;
      if (response.statusCode != 200 && response.statusCode != 201) {
        toast(messenger, errorMessage(response.body, 'ثبت نشد. دوباره امتحان کنید.'));
        return;
      }
      setState(() {
        _dirty = false;
        if (extra) {
          _extraDone = true;
        } else {
          _mainDone = true;
          _step = 1;
        }
      });
      if (extra) {
        _finish();
      } else {
        toast(messenger, 'برچسب رنگی ثبت شد', ok: true);
      }
    } catch (_) {
      toast(messenger, 'به سرور وصل نشد. اینترنت را بررسی کنید.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _finish() {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    toast(messenger, 'محصول ثبت شد. دمتان گرم!', ok: true);
  }

  Future<bool> _confirm() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('ثبت نهایی؟'),
          content: const Text('بعد از ثبت دیگر نمی‌توانید این بخش را تغییر دهید.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('برگشت')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('ثبت کن')),
          ],
        ),
      ) ??
      false;

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('بدون ثبت خارج می‌شوید؟'),
        content: const Text('چیزهایی که وارد کرده‌اید پاک می‌شود.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ادامه می‌دهم')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('خارج شو')),
        ],
      ),
    );
    if (yes == true) navigator.pop();
  }

  Future<void> _pick(_Photo photo) async {
    final messenger = ScaffoldMessenger.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('عکس باید این شکلی باشد', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(photo.sample, height: 160, fit: BoxFit.contain),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('دوربین'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, ImageSource.gallery),
                child: const Text('انتخاب از گالری'),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    final picked =
        await ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    if (picked == null || !mounted) return;
    setState(() => photo.uploading = true);
    try {
      final url = await uploadImage(File(picked.path), photo.endpoint);
      _dirty = true;
      photo
        ..saved = url
        ..file = File(picked.path);
    } on String catch (message) {
      toast(messenger, message);
    } finally {
      if (mounted) setState(() => photo.uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = _step == 0 ? _mainDone : _extraDone;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: pine,
          foregroundColor: Colors.white,
          title: Text(_isNew ? 'محصول جدید' : 'بررسی محصول',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        body: Column(
          children: [
            _header(),
            Expanded(
              // Keeps the keyboard's "next" inside the form, not on the button below it.
              child: FocusTraversalGroup(
                child: ListView(
                  key: ValueKey(_step),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: _step == 0 ? _mainFields(locked) : _extraFields(locked),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _busy || locked ? null : () => _submit(extra: _step == 1),
                        child: Text(locked
                            ? 'ثبت شد'
                            : _step == 0
                                ? 'ثبت برچسب رنگی'
                                : 'ثبت جدول ارزش غذایی'),
                      ),
                    ),
                    if (_mainDone) TextButton(onPressed: _finish, child: const Text('پایان')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final status = switch (p?.status) {
      null => null,
      'APPROVED' => ('تأیید شده', labelGreen),
      'SUSPENDED' => ('ویرایش در انتظار تأیید', labelOrange),
      _ => ('تأیید نشده', labelRed),
    };
    return Container(
      color: pine,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      BarcodeBars(code: widget.barcode, height: 34),
                      Text(widget.barcode,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(letterSpacing: 4, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                if (status != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 12),
                    child: Text(status.$1, style: TextStyle(color: status.$2, fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _stepTab(0, '۱. برچسب رنگی', _mainDone),
              const SizedBox(width: 8),
              _stepTab(1, '۲. جدول ارزش غذایی', _extraDone),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepTab(int step, String title, bool done) {
    final active = _step == step;
    return Expanded(
      child: Material(
        color: active ? mint : Colors.white.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _step = step),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title,
                    style: TextStyle(
                        color: active ? pine : Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                if (done) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.check_circle, size: 16, color: active ? pine : mint),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  Widget _photoTile(_Photo photo, bool locked, {double height = 150}) {
    final has = photo.saved.isNotEmpty;
    return Semantics(
      button: true,
      label: photo.title,
      child: GestureDetector(
        onTap: locked || photo.uploading ? null : () => _pick(photo),
        child: Container(
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: has ? leaf : const Color(0xFFC5D3CC), width: 2),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (has)
                photo.file != null
                    ? Image.file(photo.file!, fit: BoxFit.cover)
                    : Image.network(photo.url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: soft)),
              if (!has && !photo.uploading)
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_a_photo_outlined, color: leaf, size: 34),
                    const SizedBox(height: 8),
                    Text(photo.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ],
                ),
              if (has)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    color: pine.withValues(alpha: .85),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(photo.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
              if (photo.uploading)
                const ColoredBox(color: Color(0xAAFFFFFF), child: Center(child: CircularProgressIndicator())),
            ],
          ),
        ),
      ),
    );
  }

  Widget _number(String key, String label, bool locked) => TextField(
        controller: _c[key],
        readOnly: locked,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        decoration: InputDecoration(labelText: label),
      );

  /// A row of the printed label: it takes the colour of the value typed into it.
  Widget _labelRow(String key, String title, Nutrient nutrient, bool locked) {
    final level = _matter.isEmpty
        ? null
        : trafficLevel(nutrient, parseNumber(_c[key]!.text), parseNumber(_c['per']!.text),
            liquid: _matter == '0');
    final (color, word) = switch (level) {
      Level.green => (labelGreen, 'اندک'),
      Level.orange => (labelOrange, 'متوسط'),
      Level.red => (labelRed, 'زیاد'),
      null => (mist, ''),
    };
    final text = level == null ? ink : Colors.white;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 6, 6),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Expanded(
              child: Text(title, style: TextStyle(color: text, fontSize: 16, fontWeight: FontWeight.w800))),
          Text(word, style: TextStyle(color: text, fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(width: 12),
          SizedBox(
            width: 110,
            child: TextField(
              controller: _c[key],
              readOnly: locked,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.next,
              textAlign: TextAlign.center,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
              decoration: const InputDecoration(
                fillColor: Colors.white,
                isDense: true,
                hintText: 'گرم',
                contentPadding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _mainFields(bool locked) {
    final old = p?.pictureOld ?? '';
    return [
      if (old.isNotEmpty)
        _card([
          const Text('عکس قبلی این محصول', style: TextStyle(color: soft)),
          const SizedBox(height: 8),
          Image.network(old, height: 160, errorBuilder: (_, __, ___) => const Text('عکس باز نشد')),
        ]),
      Row(
        children: [
          Expanded(child: _photoTile(_front, locked)),
          const SizedBox(width: 12),
          Expanded(child: _photoTile(_label, locked)),
        ],
      ),
      const SizedBox(height: 16),
      _card([
        SegmentedButton<String>(
          emptySelectionAllowed: true,
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: '1', label: Text('خوراکی'), icon: Icon(Icons.cookie_outlined)),
            ButtonSegment(value: '0', label: Text('نوشیدنی'), icon: Icon(Icons.local_drink_outlined)),
          ],
          selected: {if (_matter == '0' || _matter == '1') _matter},
          onSelectionChanged: locked ? null : (s) => setState(() => _matter = s.isEmpty ? _matter : s.first),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _number('per', _matter == '0' ? 'در هر (میلی‌لیتر)' : 'در هر (گرم)', locked)),
            const SizedBox(width: 10),
            Expanded(child: _number('calorie', 'انرژی (کیلوکالری)', locked)),
          ],
        ),
        const SizedBox(height: 14),
        _labelRow('sugar', 'قند', Nutrient.sugar, locked),
        _labelRow('fat', 'چربی', Nutrient.fat, locked),
        _labelRow('salt', 'نمک', Nutrient.salt, locked),
        _labelRow('trans_fatty_acids', 'ترانس', Nutrient.trans, locked),
        const SizedBox(height: 4),
        const Text('رنگ‌ها را با برچسب روی بسته مقایسه کنید. اگر فرق داشت، عدد را دوباره ببینید.',
            style: TextStyle(color: soft, fontSize: 12)),
      ]),
      _card([
        TextField(
            controller: _c['product_name'],
            readOnly: locked,
            decoration: const InputDecoration(labelText: 'نام محصول (اختیاری)')),
        const SizedBox(height: 10),
        TextField(
            controller: _c['brand'],
            readOnly: locked,
            decoration: const InputDecoration(labelText: 'برند (اختیاری)')),
      ]),
    ];
  }

  List<Widget> _extraFields(bool locked) {
    const fields = [
      ('per_ext', 'مقدار مبنا'),
      ('calorie_ext', 'انرژی کل'),
      ('total_fat', 'چربی کل'),
      ('saturated_fat', 'چربی اشباع'),
      ('unsaturated_fat', 'چربی غیراشباع'),
      ('trans_fat', 'چربی ترانس'),
      ('carbohydrate', 'کربوهیدرات'),
      ('sugar_ext', 'قند افزوده'),
      ('protein', 'پروتئین'),
      ('fiber', 'فیبر'),
      ('salt_ext', 'نمک کل'),
      ('sodium', 'سدیم'),
      ('cholesterol', 'کلسترول'),
    ];
    return [
      _photoTile(_table, locked, height: 190),
      const SizedBox(height: 16),
      _card([
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (key, label) in fields)
                SizedBox(width: (box.maxWidth - 10) / 2, child: _number(key, label, locked)),
            ],
          ),
        ),
      ]),
    ];
  }
}
