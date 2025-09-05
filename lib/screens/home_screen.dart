import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:lottie/lottie.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

// 🔧 DOĞRU IMPORT (dosyan bu klasörde: lib/screens/ads/ad_helper.dart)
import 'ads/ad_helper.dart';

import 'card_result_screen.dart';
import 'selection_screen.dart';
import 'auth_screen.dart';

class HomeScreen extends StatefulWidget {
  static const routeName = '/home';
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  int lifeCount = 2;
  late final AnimationController _animationController;

  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  // Rewarded yönetimi
  RewardedAd? _rewardedAd;
  bool _isRewardedAdReady = false;
  bool _showingAd = false; // çifte tıklamayı engelle

  final List<String> _fixedComments = [
    "Bugün cesaretle ilerle, yeni fırsatlar seni bekliyor.",
    "Sabırlı ol, zorluklar geçici ve başarı yakın.",
    "Sevgiye ve iç sesine kulak ver, iç huzurun önemli.",
    "Enerjini doğru alanlara harca, başarı kendiliğinden gelir.",
    "Bugün yeni başlangıçlar için uygun bir gün.",
  ];
  String? _randomComment;

  @override
  void initState() {
    super.initState();

    _animationController =
        AnimationController(vsync: this, duration: const Duration(seconds: 6))
          ..repeat();

    _randomComment = (_fixedComments..shuffle()).first;

    // Banner preload
    _bannerAd = AdHelper.loadBannerAd((ad) {
      setState(() => _isBannerAdLoaded = true);
    });

    // Rewarded preload
    _loadRewardedAd();
  }

  void _loadRewardedAd() {
    AdHelper.loadRewardedAd(
      (ad) {
        _rewardedAd = ad;
        _isRewardedAdReady = true;
        if (mounted) setState(() {});
      },
      onAdFailed: () {
        _rewardedAd = null;
        _isRewardedAdReady = false;
        if (mounted) setState(() {});
      },
    );
  }

  Future<void> _showRewardedAd() async {
    if (_showingAd) return;
    _showingAd = true;

    if (!_isRewardedAdReady || !AdHelper.isRewardedReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reklam hazırlanıyor, lütfen birkaç saniye sonra tekrar deneyin.'),
        ),
      );
      _loadRewardedAd(); // garanti olsun
      _showingAd = false;
      return;
    }

    final shown = await AdHelper.showRewarded(
      onEarned: (r) {
        setState(() => lifeCount++);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reklam izlendi, 1 can hakkı kazandınız!')),
        );
      },
    );

    if (!shown) {
      _loadRewardedAd();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reklam şu an hazır değil. Birazdan tekrar deneyin.')),
      );
    } else {
      _rewardedAd = null;
      _isRewardedAdReady = false;
    }

    _showingAd = false;
  }

  @override
  void dispose() {
    _animationController.dispose();
    _bannerAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }

  void _decreaseLife() {
    if (lifeCount > 0) {
      setState(() => lifeCount--);
    }
  }

  void _signOut() async {
    await _auth.signOut();
    if (mounted) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AuthScreen.routeName, (route) => false);
    }
  }

  void _launchWebsite() async {
    const url = 'https://www.blackwall.site';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Web sitesi açılamadı.')),
      );
    }
  }

  void _tryAction(String route) {
    if (lifeCount > 0) {
      _decreaseLife();
      Navigator.pushNamed(context, route);
    } else {
      _showAdDialog();
    }
  }

  void _showAdDialog() {
    showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black87,
        title: const Text('Reklam İzle',
            style: TextStyle(color: Colors.cyanAccent)),
        content: const Text(
          'Can hakkın bitti. Reklam izleyerek 1 can kazanabilirsin.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child:
                const Text('İptal', style: TextStyle(color: Colors.redAccent)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
              _showRewardedAd();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent),
            child: const Text('Reklam İzle',
                style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _buildCyberButton(String text, VoidCallback onPressed) {
    final isEnabled = lifeCount > 0;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      opacity: isEnabled ? 1.0 : 0.5,
      child: ElevatedButton(
        onPressed: isEnabled ? onPressed : () => _showAdDialog(),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          minimumSize: const Size.fromHeight(60),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          elevation: 15,
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Drawer _buildDrawer(String displayName) {
    return Drawer(
      backgroundColor: Colors.black,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Colors.black87),
            child: Column(
              children: [
                const Icon(Icons.account_circle, size: 70, color: Colors.white70),
                const SizedBox(height: 8),
                Text(
                  displayName,
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          _buildDrawerItem(Icons.auto_stories, 'Günün Kartı', () {
            _tryAction(CardResultScreen.routeName);
          }),
          _buildDrawerItem(Icons.layers, '3 Kartlı Açılım', () {
            _tryAction(SelectionScreen.routeName);
          }),
          _buildDrawerItem(Icons.star, 'Pentagram Açılımı', () {
            _tryAction('/pentagram_select');
          }),
          _buildDrawerItem(
            Icons.video_call, 'Reklam İzle & Can Kazan', _showRewardedAd,
            iconColor: Colors.greenAccent,
          ),
          _buildDrawerItem(Icons.logout, 'Çıkış Yap', _signOut,
              iconColor: Colors.redAccent),
          const Divider(color: Colors.white12),
          _buildDrawerItem(Icons.web, "BLACKWALL ", _launchWebsite,
              iconColor: Colors.blue),
          const SizedBox(height: 20),
          const Center(child: Text("© 2025 NEOKLOTHO", style: TextStyle(color: Colors.white54))),
          const Center(child: Text("Author: NEOKLOTHO", style: TextStyle(color: Colors.white54))),
          const SizedBox(height: 8),
          Center(
            child: SizedBox(
              width: 120,
              height: 120,
              child: Image.asset('assets/images/back22.png', fit: BoxFit.contain),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String text, VoidCallback onTap,
      {Color iconColor = Colors.cyanAccent}) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(text, style: TextStyle(color: iconColor)),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final displayName = user?.displayName?.isNotEmpty == true
        ? user!.displayName!
        : (user?.email ?? "Misafir");

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: Row(
          children: [
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                ' $displayName',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.favorite, color: Colors.redAccent, size: 28),
                const SizedBox(width: 6),
                Text(
                  '$lifeCount',
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      drawer: _buildDrawer(displayName),
      body: Stack(
        children: [
          Positioned.fill(
            child: Lottie.asset('assets/animations/4.json', fit: BoxFit.cover, repeat: true),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        final baseAngle = _animationController.value * 2 * pi;
                        return SizedBox(
                          width: 200, height: 200,
                          child: Stack(
                            alignment: Alignment.center,
                            children: List.generate(10, (i) {
                              final progress = (_animationController.value + i * 0.1) % 1.0;
                              final distance = Curves.easeOut.transform(progress) * 100;
                              final angle = baseAngle + (6 * pi / 10) * i;
                              final offsetX = distance * cos(angle);
                              final offsetY = distance * sin(angle);
                              return Positioned(
                                left: 100 + offsetX - 25,
                                top: 100 + offsetY - 40,
                                child: Opacity(
                                  opacity: (1 - progress).clamp(0.0, 1.0),
                                  child: Transform.rotate(
                                    angle: angle + pi / 2,
                                    child: Container(
                                      width: 50, height: 80,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        image: const DecorationImage(
                                          image: AssetImage('assets/images/back2.png'),
                                          fit: BoxFit.cover,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.cyanAccent.withOpacity(0.5),
                                            blurRadius: 4, spreadRadius: 1,
                                          )
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      _randomComment ?? "Yorum yükleniyor...",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  _buildCyberButton("Günün Kartı", () {
                    _tryAction(CardResultScreen.routeName);
                  }),
                  const SizedBox(height: 10),
                  _buildCyberButton("3 Kartlı Açılım", () {
                    _tryAction(SelectionScreen.routeName);
                  }),
                  const SizedBox(height: 10),
                  _buildCyberButton("Pentagram Açılımı", () {
                    _tryAction('/pentagram_select');
                  }),
                  const SizedBox(height: 10),
                  Text(
                    'Can haklarını reklam izleyerek yenileyebilirsin.',
                    style: TextStyle(color: Colors.white.withOpacity(0.7)),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '© 2025 NEO KLOTHO',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 60, height: 60,
                    child: Image.asset('assets/images/back22.png', fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          if (_isBannerAdLoaded && _bannerAd != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
