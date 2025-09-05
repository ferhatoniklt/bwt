import 'package:bw_tarot/screens/ads/ad_helper.dart';
import 'package:bw_tarot/login_screen.dart';
import 'package:bw_tarot/register_screen.dart' as reg;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart'; // Firebase Core'u ekle
import 'screens/pentagram_selection_screen.dart';
import 'screens/pentagram_result_screen.dart';
import 'services/tarot_service.dart';
import 'screens/auth_screen.dart'; // Ensure this file exports AuthScreen with a static routeName
import 'screens/info_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

// Ensure AuthScreen is imported from the correct path and that it defines 'routeName' as a static member.
import 'screens/home_screen.dart';
import 'screens/selection_screen.dart';
import 'screens/card_result_screen.dart';
import 'screens/spread_result_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();

  await Firebase.initializeApp(); // Firebase'i burada başlat!
  await MobileAds.instance.initialize(); // << önemli
  AdHelper.warmup();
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
        PentagramSelectionScreen.routeName: (_) =>
            const PentagramSelectionScreen(),
        PentagramResultScreen.routeName: (_) => const PentagramResultScreen(),
      },
    );
  }
}
