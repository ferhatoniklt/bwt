import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/tarot_service.dart';
import '../services/chat_service.dart';
import '../widgets/card_view.dart';

class SpreadResultScreen extends StatefulWidget {
  static const routeName = '/spread_result';
  const SpreadResultScreen({Key? key}) : super(key: key);

  @override
  State<SpreadResultScreen> createState() => _SpreadResultScreenState();
}

class _SpreadResultScreenState extends State<SpreadResultScreen> {
  final GlobalKey _screenKey = GlobalKey();
  late Future<String> _commentFuture;
  final FlutterTts _flutterTts = FlutterTts();
  String? _commentText;

  @override
  void initState() {
    super.initState();
    final tarot = context.read<TarotService>();
    final chat = ChatService();
    final spread = tarot.spreadCards;

    final cardsAsMap = spread
        .map((card) => {
              'name': card.name,
              'uprightMeaning': card.uprightMeaning,
              'reversedMeaning': card.reversedMeaning,
            })
        .toList();

    _commentFuture = chat.getSpreadTarotComment(cards: cardsAsMap);
  }

  Future<void> _speak(String text) async {
    String cleanedText = _cleanText(text);
    await _flutterTts.setLanguage("tr-TR");
    await _flutterTts.setPitch(1);
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.speak(cleanedText);
  }

  String _cleanText(String text) {
    final emojiRegex = RegExp(
        r'[\u{1F600}-\u{1F64F}]|' // Emoticons
        r'[\u{1F300}-\u{1F5FF}]|' // Symbols & Pictographs
        r'[\u{1F680}-\u{1F6FF}]|' // Transport & Map
        r'[\u{1F1E6}-\u{1F1FF}]|' // Flags
        r'[\u{2600}-\u{26FF}]|' // Misc symbols
        r'[\u{2700}-\u{27BF}]',
        unicode: true);
    final punctuationRegex = RegExp(r'[^\w\sğüşıöçĞÜŞİÖÇ]');
    return text.replaceAll(emojiRegex, '').replaceAll(punctuationRegex, '');
  }

  Future<void> _shareScreenshotAndComment() async {
    try {
      RenderRepaintBoundary boundary = _screenKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        Uint8List pngBytes = byteData.buffer.asUint8List();
        final tempDir = await getTemporaryDirectory();
        final file = await File('${tempDir.path}/spread_result.png').create();
        await file.writeAsBytes(pngBytes);
        await Share.shareXFiles(
          [XFile(file.path)],
          text: _commentText ?? '3 Kart Açılımı Yorumum',
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paylaşım sırasında hata oluştu: $e')),
      );
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spread = context.watch<TarotService>().spreadCards;
    final positions = ['Geçmiş', 'Şimdi', 'Gelecek'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('3 Kart Açılımı'),
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              if (_commentText != null && _commentText!.isNotEmpty) {
                _shareScreenshotAndComment();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Paylaşılacak yorum henüz hazır değil.')),
                );
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Lottie animasyon arka plan olarak tam ekran
          Positioned.fill(
            child: Image.asset(
              'assets/animations/bgs.jpg',
              fit: BoxFit.cover,
            ),
          ),

          // Üstüne hafif transparan degrade
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withOpacity(0.3),
                    const Color.fromARGB(255, 14, 10, 20).withOpacity(0.3),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),

          // İçerik
          RepaintBoundary(
            key: _screenKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Kartlar
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.28,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(spread.length, (i) {
                        return Flexible(
                          child: Column(
                            children: [
                              Text(
                                positions[i],
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Expanded(
                                child:
                                    CardView(card: spread[i], isUpright: true),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Anlamlar
                  ...List.generate(spread.length, (i) {
                    final card = spread[i];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${positions[i]}: ${card.name}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          card.uprightMeaning,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  }),

                  const Divider(color: Colors.white),
                  const SizedBox(height: 8),

                  // Yorum + Sesli Oku
                  FutureBuilder<String>(
                    future: _commentFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: Column(
                            children: [
                              CircularProgressIndicator(color: Colors.white),
                              SizedBox(height: 12),
                              Text(
                                'Tarot yorumunuz hazırlanıyor...',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        );
                      }

                      if (snapshot.hasError || !snapshot.hasData) {
                        return const Text(
                          'Yorum alınamadı.',
                          style: TextStyle(color: Colors.white),
                        );
                      }

                      _commentText = snapshot.data;

                      return Column(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              if (_commentText != null) _speak(_commentText!);
                            },
                            icon: const Icon(Icons.volume_up,
                                color: Colors.black),
                            label: const Text('Sesli Oku',
                                style: TextStyle(color: Colors.black)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.cyanAccent,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 20),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Text(
                              _commentText!,
                              style: const TextStyle(
                                  fontSize: 16, color: Colors.white),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
