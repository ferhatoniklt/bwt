import 'dart:math';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';

import '../models/tarot_card.dart';
import '../services/tarot_service.dart';
import 'spread_result_screen.dart';
import 'ads/ad_helper.dart'; // ← DOĞRU IMPORT
import '../widgets/banner_ad_widget.dart';

class SelectionScreen extends StatefulWidget {
  static const routeName = '/select';
  const SelectionScreen({Key? key}) : super(key: key);

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen>
    with SingleTickerProviderStateMixin {
  final List<int> _selectedIndices = [];
  final List<int> _visibleCardIndices = [];
  bool _isDealing = false;
  int _dealIndex = 0;
  double _rotationOffset = 0;

  @override
  void initState() {
    super.initState();

    // Bu ekrana gelince reklam preload olsun (hazır değilse arkaplanda dener)
    AdHelper.loadRewardedAd((_) {}, onAdFailed: (error) {});

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startDealingCards();
    });
  }

  Future<void> _startDealingCards() async {
    final tarot = context.read<TarotService>();
    tarot.shuffleDeck();
    if (!mounted) return;
    setState(() {
      _selectedIndices.clear();
      _visibleCardIndices.clear();
      _dealIndex = 0;
      _rotationOffset = 0;
      _isDealing = true;
    });

    while (_dealIndex < tarot.deck.length) {
      await Future.delayed(const Duration(milliseconds: 10));
      if (!mounted) return;
      setState(() {
        _visibleCardIndices.add(_dealIndex);
        _dealIndex++;
      });
    }

    if (!mounted) return;
    setState(() => _isDealing = false);
  }

  // Reklamı izledikten sonra SONUÇ sayfasına gideceğiz (ödül şart)
  Future<void> _showRewardedAdAndNavigate() async {
    if (!AdHelper.isRewardedReady) {
      // Hazır değilse kullanıcıya bildir ve yüklemeyi tetikle
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Reklam hazırlanıyor, lütfen birkaç saniye sonra tekrar deneyin.'),
        ),
      );
      AdHelper.loadRewardedAd((_) {}, onAdFailed: (error) {});
      return;
    }

    final shown = await AdHelper.showRewarded(
      onEarned: (reward) {
        // ÖDÜL alındı → sonuç ekranına geç
        _goToSpreadResult();
      },
    );

    if (!shown) {
      // Nadir bir yarış koşulu: yeniden preload et
      AdHelper.loadRewardedAd((_) {}, onAdFailed: (error) {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Reklam şu an gösterilemedi, birazdan tekrar deneyin.')),
      );
    }
  }

  void _goToSpreadResult() {
    final tarot = context.read<TarotService>();
    tarot.spreadCards = _selectedIndices.map((i) => tarot.deck[i]).toList();
    Navigator.pushNamed(context, SpreadResultScreen.routeName);
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _onCardTap(int index) {
    setState(() {
      if (_selectedIndices.contains(index)) {
        _selectedIndices.remove(index);
      } else {
        if (_selectedIndices.length < 3) {
          _selectedIndices.add(index);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tarot = context.watch<TarotService>();
    final deck = tarot.deck;
    final size = MediaQuery.of(context).size;
    final radius = size.width * 0.35;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/animations/bgs.jpg',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 50),
                const Text('3 Kart Açılımı',
                    style: TextStyle(fontSize: 28, color: Colors.white)),
                const SizedBox(height: 6),
                const Text('Seçilen Kartlar',
                    style: TextStyle(color: Colors.white54)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 140,
                  child: _selectedIndices.isEmpty
                      ? const Center(
                          child: Text('Kart seçmek için dokunun...',
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 16)),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: _selectedIndices.map((index) {
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6.0),
                              child: CardWidget(
                                card: deck[index],
                                isSelected: true,
                                showFront: true,
                                onTap: () => _onCardTap(index),
                              ),
                            );
                          }).toList(),
                        ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GestureDetector(
                    onHorizontalDragUpdate: (details) {
                      setState(
                          () => _rotationOffset += details.delta.dx * 0.005);
                    },
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: List.generate(_visibleCardIndices.length,
                            (visibleIndex) {
                          final index = _visibleCardIndices[visibleIndex];
                          final angle =
                              (2 * pi * index / deck.length) + _rotationOffset;
                          final x = radius * cos(angle);
                          final y = radius * sin(angle);

                          return AnimatedPositioned(
                            duration: const Duration(milliseconds: 600),
                            curve: Curves.easeOutBack,
                            left: size.width / 2 + x - size.width * 0.1,
                            top: size.height / 2.5 + y - size.height * 0.1,
                            child: Transform.rotate(
                              angle: angle + pi / 2,
                              child: CardWidget(
                                card: deck[index],
                                isSelected: _selectedIndices.contains(index),
                                showFront: _selectedIndices.contains(index),
                                onTap: () => _onCardTap(index),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _isDealing ? null : _startDealingCards,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Yeniden Dağıt'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _selectedIndices.length == 3
                          ? _showRewardedAdAndNavigate
                          : null,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Kartları Göster'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.only(top: 8),
                child: BannerAdWidget(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CardWidget extends StatelessWidget {
  final TarotCard card;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showFront;

  const CardWidget({
    Key? key,
    required this.card,
    required this.isSelected,
    required this.onTap,
    required this.showFront,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 3),
        width: size.width * 0.23,
        height: size.height * 0.23,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.cyanAccent.withOpacity(0.7),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ]
              : [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            showFront ? card.imagePath : 'assets/images/back2.png',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
