// lib/screens/home_screen.dart
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:lottie/lottie.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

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

// üst importlarda yoksa ekle

class _OrbitCards extends StatelessWidget {
  const _OrbitCards({required this.controller});
  final Animation<double> controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final W = constraints.maxWidth;
            final H = constraints.maxHeight;
            final cx = W / 2;
            final cy = H / 2;

            // ---- Parametreler (ruh ayarı) ----
            final double t = controller.value * 2 * pi;
            const int count = 7;
            final double baseR = (W < H ? W : H) * 0.38;  // yörünge
            const double ell = 0.55;                      // elips oranı
            const double cardW = 56, cardH = 90;

            // Neon nabız (0..1)
            final pulse = (0.5 + 0.5 * sin(t * 1.2)).clamp(0.0, 1.0);

            // Glitch tetikleyici (nadir, kısa)
            final glitchTrig = sin(t * 7.0);
            final bool glitch = glitchTrig > 0.93;          // %7-8 civarı
            final double glitchJitter = glitch ? (sin(t * 90) * 2.5) : 0.0;

            // RGB kanal kayması (chromatic aberration)
            final rgbShift = glitch ? 2.0 : (0.6 + 1.4 * pulse); // px

            // Halo boyutu
            final haloSize = (W < H ? W : H) * (0.90 + 0.04 * pulse);

            // Kart listeleri
            final items = <_OrbitItem>[];
            final trails = <_OrbitItem>[];

            // Ana kartlar (derinlik, ölçek, opaklık, tilt)
            for (int i = 0; i < count; i++) {
              final a = t + (2 * pi / count) * i;
              final jitterA = a + (glitch ? sin(t * 70 + i) * 0.02 : 0.0);

              final dx = baseR * cos(jitterA);
              final dy = baseR * ell * sin(jitterA);

              final depth = (sin(jitterA) + 1) / 2; // 0..1
              final scale = 0.82 + 0.28 * depth;
              final opacity = 0.40 + 0.60 * depth;
              final tilt = 0.10 * sin(jitterA);

              items.add(
                _OrbitItem(
                  x: cx + dx - (cardW / 2) + glitchJitter,
                  y: cy + dy - (cardH / 2) - glitchJitter,
                  z: depth,
                  child: _ChromaticCard(
                    width: cardW,
                    height: cardH,
                    imagePath: 'assets/images/back2.png',
                    rgbShift: rgbShift,
                    opacity: opacity,
                    tilt: tilt,
                    scale: scale,
                  ),
                ),
              );
            }

            // Trail (hafif iz)
            for (int i = 0; i < count; i++) {
              final aTrail = t - 0.20 + (2 * pi / count) * i;
              final dx = baseR * cos(aTrail);
              final dy = baseR * ell * sin(aTrail);
              final depth = (sin(aTrail) + 1) / 2;
              final scale = 0.78 + 0.18 * depth;

              trails.add(
                _OrbitItem(
                  x: cx + dx - (cardW / 2),
                  y: cy + dy - (cardH / 2),
                  z: depth * 0.99,
                  child: Transform.scale(
                    scale: scale,
                    child: Container(
                      width: cardW,
                      height: cardH,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: const Color.fromARGB(0, 0, 229, 255).withOpacity(0.06),
                      ),
                    ),
                  ),
                ),
              );
            }

            items.sort((a, b) => a.z.compareTo(b.z));
            trails.sort((a, b) => a.z.compareTo(b.z));

            return Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                // Neon pulse halo
                Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: haloSize,
                    height: haloSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          // ignore: deprecated_member_use
                          color: const Color.fromARGB(255, 0, 0, 0).withOpacity(0.18 + 0.20 * pulse),
                          blurRadius: 20 + 40 * pulse,
                          spreadRadius: 1 + 3 * pulse,
                        ),
                      ],
                      gradient: RadialGradient(
                        colors: [
                          // ignore: deprecated_member_use
                          const Color.fromARGB(255, 0, 0, 0).withOpacity(0.12 + 0.10 * pulse),
                          Colors.transparent,
                        ],
                        stops: const [0.25, 1.0],
                      ),
                    ),
                  ),
                ),

                // İnce çember + scanline overlay
                Center(
                  child: Container(
                    width: haloSize * 0.85,
                    height: haloSize * 0.85,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      
                    ),
                  ),
                ),

                // Trails
                for (final it in trails)
                  Positioned(left: it.x, top: it.y, child: it.child),

                // Ana kartlar
                for (final it in items)
                  Positioned(left: it.x, top: it.y, child: it.child),

                // Glitch slice overlay (çok hafif ve kısa)
                if (glitch)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: _GlitchSlices(intensity: 6, seed: t),
                    ),
                  ),

                // CRT scanline (çok hafif)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ScanlinePainter(opacity: 0.06 + 0.04 * pulse),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _OrbitItem {
  _OrbitItem({required this.x, required this.y, required this.z, required this.child});
  final double x, y, z;
  final Widget child;
}

/// RGB kanal kayması + tilt + scale + hafif blur (glow hissi)
class _ChromaticCard extends StatelessWidget {
  const _ChromaticCard({
    required this.width,
    required this.height,
    required this.imagePath,
    required this.rgbShift,
    required this.opacity,
    required this.tilt,
    required this.scale,
  });

  final double width, height;
  final String imagePath;
  final double rgbShift; // px
  final double opacity;
  final double tilt;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(imagePath, fit: BoxFit.cover),
    );

    // 3 kanal (R/G/B) hafif ofset + additive hissi
    return Transform.rotate(
      angle: tilt,
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: Stack(
            children: [
              // hafif blur arka plan (neon yumuşatma)
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 0.8, sigmaY: 0.8),
                  child: const SizedBox(),
                ),
              ),
              // Orijinal
              card,
              // B kanalı
              Positioned(
                left: rgbShift,
                top: 0,
                child: _tinted(card, const Color.fromARGB(0, 0, 229, 255).withOpacity(0.08)),
              ),
              // R kanalı
              Positioned(
                left: -rgbShift,
                top: 0,
                child: _tinted(card, const Color.fromARGB(0, 255, 255, 255).withOpacity(0.08)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tinted(Widget child, Color tint) {
    return ColorFiltered(
      colorFilter: ColorFilter.mode(tint, BlendMode.plus),
      child: child,
    );
  }
}

/// Kısa süreli “dilim” kaydırmaları (glitch hissi)
class _GlitchSlices extends StatelessWidget {
  const _GlitchSlices({required this.intensity, required this.seed});
  final int intensity;
  final double seed;

  @override
  Widget build(BuildContext context) {
    final slices = List.generate(intensity, (i) {
      final y = (i / intensity);
      final h = 0.02 + (0.02 * (i % 3));       // dilim yüksekliği
      final dx = (sin(seed * 80 + i * 17) * 12); // yatay kayma
      return Positioned(
        left: dx,
        right: -dx,
        top: y * 1.0 * MediaQuery.of(context).size.height * 0.24,
        height: h * MediaQuery.of(context).size.height * 0.24,
        child: Container(
          color: Colors.white.withOpacity(0.02 + (i % 2 == 0 ? 0.02 : 0.0)),
        ),
      );
    });

    return Stack(children: slices);
  }
}

/// Hafif CRT yatay çizgiler
class _ScanlinePainter extends CustomPainter {
  _ScanlinePainter({required this.opacity});
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(opacity)
      ..strokeWidth = 1;

    const gap = 3.0; // çizgiler arası piksel
    for (double y = 0; y < size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter old) =>
      old.opacity != opacity;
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

  final List<String> _fixedComments = const [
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

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(
        period: const Duration(seconds: 6),
      ); // 🔁 period verildi

    _randomComment = (_fixedComments.toList()..shuffle()).first;

    _bannerAd = AdHelper.loadBannerAd((ad) {
      setState(() => _isBannerAdLoaded = true);
    });

    _loadRewardedAd();
  }

  void _loadRewardedAd() {
    AdHelper.loadRewardedAd(
      (ad) {
        _rewardedAd = ad;
        _isRewardedAdReady = true;
        if (mounted) setState(() {});
      },
      onAdFailed: (error) {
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
          content: Text(
              'Reklam hazırlanıyor, lütfen birkaç saniye sonra tekrar deneyin.'),
        ),
      );
      _loadRewardedAd(); // garanti olsun
    } else {
      final shown = await AdHelper.showRewarded(
        onEarned: (r) {
          setState(() => lifeCount++);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Reklam izlendi, 1 can hakkı kazandınız!')),
          );
        },
      );
      if (!shown) {
        _loadRewardedAd();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Reklam şu an hazır değil. Birazdan tekrar deneyin.')),
        );
      } else {
        _rewardedAd = null;
        _isRewardedAdReady = false;
      }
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
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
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
        backgroundColor: const Color(0xFF0F1116),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reklam İzle',
            style: TextStyle(color: Colors.cyanAccent)),
        content: const Text(
          'Can hakkın bitti. Reklam izleyerek 1 can kazanabilirsin.',
          style: TextStyle(color: Colors.white70),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.cyanAccent,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Reklam İzle'),
          ),
        ],
      ),
    );
  }

  // ---------- UI Helpers (tasarım) ----------
  Widget _glassCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
            boxShadow: const [
              BoxShadow(
                blurRadius: 16,
                spreadRadius: -10,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _gradientButton({
    required String text,
    required VoidCallback onTap,
    required IconData icon,
    bool enabled = true,
  }) {
    final Widget content = Container(
      height: 64,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: enabled
            ? const LinearGradient(
                colors: [
                  Color(0xFF0B132B),
                 Color(0xFF1F2A44)
                ],
              )
            : LinearGradient(
                colors: [
                  const Color.fromARGB(255, 255, 255, 255),
                  const Color.fromARGB(255, 255, 255, 255)
                ],
              ),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: const Color.fromARGB(255, 255, 255, 255).withOpacity(0.5),
                  blurRadius: 5,
                  spreadRadius: -4,
                  offset: const Offset(0, 10),
                ),
              ]
            : [],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Icon(icon, color: Colors.black, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: enabled
                    ? const Color.fromARGB(255, 255, 255, 255)
                    : const Color.fromARGB(255, 255, 255, 255),
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
          if (enabled)
            const Padding(
              padding: EdgeInsets.only(right: 14),
              child: Icon(Icons.arrow_forward_rounded, color: Colors.black),
            ),
        ],
      ),
    );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: enabled ? 1 : 0.55,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: enabled ? onTap : _showAdDialog,
        child: content,
      ),
    );
  }

  Drawer _buildDrawer(String displayName) {
    return Drawer(
      backgroundColor: const Color(0xFF0C0E14),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            height: 160,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF111827), Color(0xFF0C0E14)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.white12,
                    child: Icon(Icons.account_circle,
                        size: 56, color: Colors.white70),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    displayName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          _drawerItem(Icons.auto_stories, 'Günün Kartı', () {
            _tryAction(CardResultScreen.routeName);
          }),
          _drawerItem(Icons.layers, '3 Kartlı Açılım', () {
            _tryAction(SelectionScreen.routeName);
          }),
          _drawerItem(Icons.star, 'Pentagram Açılımı', () {
            _tryAction('/pentagram_select');
          }),
          _drawerItem(
              Icons.video_call, 'Reklam İzle & Can Kazan', _showRewardedAd,
              color: const Color.fromARGB(255, 0, 0, 0)),
          const Divider(color: Colors.white10),
          _drawerItem(Icons.web, "BLACKWALL", _launchWebsite,
              color: Colors.cyanAccent),
          _drawerItem(Icons.logout, 'Çıkış Yap', _signOut,
              color: Colors.redAccent),
          const SizedBox(height: 12),
          const Center(
            child: Text("© 2025 NEO KLOTHO",
                style: TextStyle(color: Colors.white38, fontSize: 12)),
          ),
          const SizedBox(height: 8),
          Center(
            child: SizedBox(
              width: 100,
              height: 100,
              child:
                  Image.asset('assets/images/back22.png', fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _drawerItem(IconData icon, String text, VoidCallback onTap,
      {Color color = Colors.cyanAccent}) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(text, style: TextStyle(color: color)),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final displayName = (user?.displayName?.isNotEmpty ?? false)
        ? user!.displayName!
        : (user?.email ?? "Misafir");

    // Altta banner için güvenli boşluk
    final bottomPadding = (_isBannerAdLoaded && _bannerAd != null)
        ? _bannerAd!.size.height.toDouble() + 8
        : 0.0;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0B132B), Color(0xFF1F2A44)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: AppBar(
            backgroundColor: const Color.fromARGB(0, 255, 255, 255),
            elevation: 0,
            titleSpacing: 12,
            title: Row(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.cyanAccent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    displayName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                _lifePill(),
              ],
            ),
          ),
        ),
      ),
      drawer: _buildDrawer(displayName),
      body: Stack(
        children: [
          // Arka plan
          Positioned.fill(
            child: Image.asset(
              'assets/animations/bgs.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Karanlık/okunabilirlik katmanı
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black87, Colors.transparent, Colors.black87],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          // İçerik
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomPadding),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Üst profil+yorum cam kartı
                    _glassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.person_outline,
                                    color: Colors.cyanAccent, size: 28),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Hoş geldin, $displayName',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _randomComment ?? "Yorum yükleniyor...",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 15,
                              fontStyle: FontStyle.italic,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Yüzen kart animasyonu (senin efektin)
                    // Yüzen kart animasyonu (profesyonel orbit)
                    // Kutu geniş (tam en) ve ortalı
                    // Kutu geniş (tam en) ve ortalı + TickerMode
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
  width: double.infinity,
  height: 240,
  child: _OrbitCards(controller: _animationController),
),

                    ),

                    const SizedBox(height: 20),

                    // Aksiyon butonları
                    _gradientButton(
                      text: "Günün Kartı",
                      icon: Icons.auto_stories_rounded,
                      enabled: lifeCount > 0,
                      onTap: () => _tryAction(CardResultScreen.routeName),
                    ),
                    const SizedBox(height: 12),
                    _gradientButton(
                      text: "3 Kartlı Açılım",
                      icon: Icons.layers_rounded,
                      enabled: lifeCount > 0,
                      onTap: () => _tryAction(SelectionScreen.routeName),
                    ),
                    const SizedBox(height: 12),
                    _gradientButton(
                      text: "Pentagram Açılımı",
                      icon: Icons.star_rate_rounded,
                      enabled: lifeCount > 0,
                      onTap: () => _tryAction('/pentagram_select'),
                    ),

                    const SizedBox(height: 16),
                    Text(
                      'Can haklarını reklam izleyerek yenileyebilirsin.',
                      style: TextStyle(color: Colors.white.withOpacity(0.7)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),

                    // Reklam izle butonu (sürekli erişilebilir)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showRewardedAd,
                        icon: const Icon(Icons.ondemand_video,
                            color: Colors.cyanAccent),
                        label: const Text('Reklam İzle & 1 Can Kazan',
                            style: TextStyle(
                                color: Colors.cyanAccent,
                                fontWeight: FontWeight.w700)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.cyanAccent),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),
                    Opacity(
                      opacity: 0.6,
                      child: Column(
                        children: [
                          const Text('© 2025 NEO KLOTHO',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 12)),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: 64,
                            height: 64,
                            child: Image.asset('assets/images/back22.png',
                                fit: BoxFit.contain),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Altta Banner
          if (_isBannerAdLoaded && _bannerAd != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, Colors.black54],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  padding: const EdgeInsets.only(top: 6),
                  child: SizedBox(
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    child: AdWidget(ad: _bannerAd!),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _lifePill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.favorite, color: Colors.redAccent, size: 18),
          const SizedBox(width: 6),
          Text(
            '$lifeCount',
            style: const TextStyle(
              color: Colors.redAccent,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
