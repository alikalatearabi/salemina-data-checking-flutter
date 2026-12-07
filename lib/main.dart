import 'package:flutter/material.dart';
import 'package:salemina_data/screens/home/home.dart';
import 'package:salemina_data/screens/login/login.dart';
import 'package:salemina_data/services/api.dart';
import 'package:salemina_data/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(MyApp(loggedIn: prefs.getString('token') != null));
}

class MyApp extends StatelessWidget {
  final bool loggedIn;

  const MyApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: loggedIn ? const MyHomePage() : const LoginPage(),
    );
  }
}
