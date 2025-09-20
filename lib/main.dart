// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:firebase_core/firebase_core.dart';

import 'services/tarot_service.dart';
import 'screens/auth_screen.dart';
import 'screens/info_screen.dart';
import 'screens/home_screen.dart';
import 'screens/selection_screen.dart';
import 'screens/card_result_screen.dart';
import 'screens/spread_result_screen.dart';
import 'screens/pentagram_selection_screen.dart';
import 'screens/pentagram_result_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart' as reg;

import 'screens/ads/ad_helper.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await MobileAds.instance.initialize();
  await Firebase.initializeApp();

  // İlk istekleri biraz geciktir
  AdHelper.warmup(delay: const Duration(seconds: 3));

  final tarotService = TarotService();
  await tarotService.init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => tarotService,
      child: const TarotApp(),
    ),
  );
}


class TarotApp extends StatelessWidget {
  const TarotApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tarot Cyberpunk',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        fontFamily: 'RobotoMono',
      ),
      initialRoute: AuthScreen.routeName,
      routes: {
        AuthScreen.routeName: (_) => const AuthScreen(),
        reg.RegisterScreen.routeName: (_) => const reg.RegisterScreen(),
        LoginScreen.routeName: (_) => const LoginScreen(),
        InfoScreen.routeName: (_) => const InfoScreen(),
        HomeScreen.routeName: (_) => const HomeScreen(),
        SelectionScreen.routeName: (_) => const SelectionScreen(),
        CardResultScreen.routeName: (_) => const CardResultScreen(),
        SpreadResultScreen.routeName: (_) => const SpreadResultScreen(),
        PentagramSelectionScreen.routeName: (_) => const PentagramSelectionScreen(),
        PentagramResultScreen.routeName: (_) => const PentagramResultScreen(),
      },
    );
  }
}
