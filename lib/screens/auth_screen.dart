import 'package:bw_tarot/login_screen.dart';
import 'package:bw_tarot/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:lottie/lottie.dart';
import 'info_screen.dart';

class AuthScreen extends StatefulWidget {
  static const routeName = '/';
  const AuthScreen({Key? key}) : super(key: key);

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String selectedLanguage = 'TR';

  @override
  void initState() {
    super.initState();
    _checkUser();
  }

  Future<void> _checkUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, InfoScreen.routeName);
      });
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
    if (googleUser == null) return;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    await _auth.signInWithCredential(credential);
    Navigator.pushReplacementNamed(context, InfoScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          /// 🔵 Arka Plan JSON Animasyonu
          Positioned.fill(
            child: Lottie.asset(
              'assets/animations/4.json',
              fit: BoxFit.cover,
              repeat: true,
            ),
          ),

          /// 🔵 Ana İçerik
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  /// Sağ üst köşe dil seçici
                  Align(
                    alignment: Alignment.topRight,
                    child: DropdownButton<String>(
                      dropdownColor: Colors.black87,
                      value: selectedLanguage,
                      style: const TextStyle(color: Colors.cyanAccent),
                      underline: Container(),
                      icon: const Icon(Icons.language, color: Colors.cyanAccent),
                      onChanged: (String? newValue) {
                        setState(() {
                          selectedLanguage = newValue!;
                        });
                      },
                      items: <String>['TR', 'EN']
                          .map<DropdownMenuItem<String>>(
                            (lang) => DropdownMenuItem<String>(
                              value: lang,
                              child: Text(lang),
                            ),
                          )
                          .toList(),
                    ),
                  ),

                  const Spacer(),

                  const Text(
                    "CYBER TAROT",
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      color: Color.fromARGB(255, 255, 255, 255),
                      fontSize: 28,
                      letterSpacing: 2,
                      shadows: [
                        Shadow(blurRadius: 10, color: Colors.cyanAccent),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  /// 🔘 Butonlar
                  _buildButton("Kayıt Ol", () {
                    Navigator.pushNamed(context, RegisterScreen.routeName);
                  }),
                  const SizedBox(height: 20),
                  _buildButtonWithIcon(
                    "Google ile Giriş Yap",
                    Icons.login,
                    _handleGoogleSignIn,
                  ),
                  const SizedBox(height: 20),
                  _buildButton("Giriş Yap", () {
                    Navigator.pushNamed(context, LoginScreen.routeName);
                    Icon(Icons.login_rounded, color: Colors.cyanAccent);
                  }),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () => Navigator.pushReplacementNamed(
                        context, InfoScreen.routeName),
                        
                    child: const Text(
                      'Misafir Girişi',
                      style: TextStyle(color: Colors.white70),
                      
                    ),
                  ),

                  const Spacer(),

                  /// 🔵 Alt kısım: yazar ve logo
                  const Text(
                    'Created by NEO KLOTHO',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 60,
                    height: 60,
                    child: Image.asset(
                      'assets/images/back22.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButton(String text, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.cyanAccent,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text),
    );
  }

  Widget _buildButtonWithIcon(
      String text, IconData icon, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(text),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.cyanAccent,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
