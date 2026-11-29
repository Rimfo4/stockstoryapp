import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'core/auth.dart';
import 'core/theme.dart';
import 'core/token_store.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  api.token = await TokenStore.load(); // 저장된 로그인 유지
  // 토큰 만료·무효(401) → 로그아웃하고 로그인 화면으로
  api.onUnauthorized = () async {
    await clearLogin();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  };
  runApp(StockStoryApp(loggedIn: api.token != null));
}

class StockStoryApp extends StatelessWidget {
  const StockStoryApp({super.key, required this.loggedIn});
  final bool loggedIn;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '시나리오 가상 주식',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: buildTheme(),
      home: loggedIn ? const HomeScreen() : const LoginScreen(),
    );
  }
}
