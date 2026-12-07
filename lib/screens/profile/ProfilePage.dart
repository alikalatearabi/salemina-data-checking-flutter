import 'package:flutter/material.dart';
import 'package:salemina_data/screens/login/login.dart';
import 'package:salemina_data/services/api.dart';
import 'package:salemina_data/services/profile_service.dart';
import 'package:salemina_data/ui/theme.dart';

class ProfilePage extends StatefulWidget {
  final String username;

  const ProfilePage({super.key, required this.username});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final Future<Map<String, dynamic>> _stats = fetchProfileData(widget.username);

  static const _main = {
    '7': ('محصول جدید', leaf),
    '3': ('اصلاح‌شده', labelOrange),
    '11': ('تأییدشده', labelGreen)
  };

  Future<void> _logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('خروج از حساب؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('برگشت')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('خروج')),
        ],
      ),
    );
    if (yes != true) return;
    await clearSession();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => const LoginPage()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: pine, foregroundColor: Colors.white),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _stats,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState != ConnectionState.done;
          final main = (snapshot.data?['Main_data_status'] as Map?) ?? {};
          final extra = (snapshot.data?['Extra_data_status'] as Map?) ?? {};
          int sum(Map m) => m.values.fold(0, (a, b) => a + (b as num).toInt());
          final total = sum(main);
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                decoration: const BoxDecoration(
                    color: pine, borderRadius: BorderRadius.vertical(bottom: Radius.circular(36))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.username, style: const TextStyle(color: mint, fontSize: 18)),
                    Text(loading ? '…' : '$total',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 88, height: 1.2, fontWeight: FontWeight.w900)),
                    const Text('محصول را ثبت یا بررسی کرده‌اید',
                        style: TextStyle(color: Colors.white, fontSize: 16)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (!loading && snapshot.data!.isEmpty)
                      const Text('آمار دریافت نشد. اینترنت را بررسی کنید.')
                    else if (!loading && total == 0)
                      const Text('اولین بارکد را اسکن کنید تا آمارتان اینجا بیاید.'),
                    for (final e in _main.entries)
                      if ((main[e.key] ?? 0) > 0) _bar(e.value.$1, main[e.key] as num, total, e.value.$2),
                    if (sum(extra) > 0) _bar('دارای جدول ارزش غذایی', sum(extra), total, pine),
                    const SizedBox(height: 24),
                    TextButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout, color: labelRed),
                      label: const Text('خروج از حساب', style: TextStyle(color: labelRed)),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bar(String title, num value, int total, Color color) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
                Text('$value', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: total == 0 ? 0 : (value / total).clamp(0, 1).toDouble(),
              minHeight: 8,
              color: color,
              backgroundColor: mist,
              borderRadius: BorderRadius.circular(8),
            ),
          ],
        ),
      );
}
