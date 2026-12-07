import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:salemina_data/constants.dart';
import 'package:salemina_data/screens/home/home.dart';
import 'package:salemina_data/services/api.dart';
import 'package:salemina_data/ui/theme.dart';

/// Sign in and sign up share one screen.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _invite = TextEditingController();
  bool _signUp = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _password, _confirm, _invite]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    if (_signUp && _password.text != _confirm.text) {
      toast(messenger, 'رمز و تکرار آن یکی نیستند');
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await api.post(
        Uri.parse('$baseUrl/api/auth/${_signUp ? 'register' : 'login'}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': _name.text.trim(),
          'password': _password.text.trim(),
          if (_signUp) 'inviteCode': _invite.text.trim(),
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await saveSession(response.body);
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MyHomePage()),
          (route) => false,
        );
        return;
      }
      toast(messenger, errorMessage(response.body, 'ورود انجام نشد. دوباره امتحان کنید.'));
    } catch (_) {
      toast(messenger, 'به سرور وصل نشد. اینترنت را بررسی کنید.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _field(TextEditingController c, String hint, IconData icon, {bool secret = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: secret,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon, color: soft)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: pine,
        body: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(28, 72, 28, 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DotMark(size: 72, color: mint),
                            SizedBox(height: 24),
                            Text('هر بارکد،\nیک انتخاب سالم‌تر',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 34,
                                    height: 1.35,
                                    fontWeight: FontWeight.w900)),
                            SizedBox(height: 8),
                            Text('اپ جمع‌آوری داده‌ی سالمینا', style: TextStyle(color: mint, fontSize: 15)),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                      ),
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                      child: Column(
                        children: [
                          _field(_name, 'نام کاربری', Icons.person_outline),
                          _field(_password, 'رمز عبور', Icons.lock_outline, secret: true),
                          if (_signUp) ...[
                            _field(_confirm, 'تکرار رمز عبور', Icons.lock_outline, secret: true),
                            _field(_invite, 'کد دعوت', Icons.key_outlined),
                          ],
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox.square(
                                    dimension: 22, child: CircularProgressIndicator(strokeWidth: 3))
                                : Text(_signUp ? 'ساخت حساب' : 'ورود'),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => setState(() => _signUp = !_signUp),
                            child: Text(_signUp ? 'حساب دارم، وارد می‌شوم' : 'حساب ندارم، می‌سازم'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
