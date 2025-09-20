import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';

import '../services/tarot_service.dart';
import '../services/chat_service.dart';
import '../widgets/card_view.dart';

class CardResultScreen extends StatefulWidget {
  static const routeName = '/result';
  const CardResultScreen({Key? key}) : super(key: key);

  @override
  _CardResultScreenState createState() => _CardResultScreenState();
}

class _CardResultScreenState extends State<CardResultScreen> {
  Future<String>? _commentFuture;
  bool isUpright = true;
  late TarotService tarotService;
  final GlobalKey _screenKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    tarotService = context.read<TarotService>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (tarotService.todaysCard == null) {
        tarotService.drawTodaysCard();
      }

      final card = tarotService.todaysCard;
      if (card != null) {
        final chat = ChatService();
        isUpright = DateTime.now().millisecondsSinceEpoch % 2 == 0;

        setState(() {
          _commentFuture = chat.getDailyTarotComment(
            cardName: card.name,
            isUpright: isUpright,
            uprightMeaning: card.uprightMeaning,
            reversedMeaning: card.reversedMeaning,
          );
        });
      }
    });
  }

  Future<void> _shareScreenshotAndComment(String comment) async {
    try {
      final renderObject = _screenKey.currentContext?.findRenderObject();
      if (renderObject == null || renderObject is! RenderRepaintBoundary) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ekran görüntüsü alınamadı.')),
        );
        return;
      }
      RenderRepaintBoundary boundary = renderObject;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ekran görüntüsü alınamadı.')),
        );
        return;
      }
      Uint8List pngBytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/tarot_result.png').create();
      await file.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: comment,
        subject: 'Günlük Tarot Yorumum',
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paylaşım sırasında hata oluştu: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = context.watch<TarotService>().todaysCard;

    if (card == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Yükleniyor...')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(card.name),
        actions: [
          if (_commentFuture != null)
            FutureBuilder<String>(
              future: _commentFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done &&
                    snapshot.hasData &&
                    snapshot.data!.isNotEmpty) {
                  return IconButton(
                    icon: const Icon(Icons.share),
                    onPressed: () => _shareScreenshotAndComment(snapshot.data!),
                    tooltip: 'Paylaş',
                  );
                }
                return const SizedBox.shrink();
              },
            )
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/animations/bgs.jpg',
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: RepaintBoundary(
              key: _screenKey,
              child: Column(
                children: [
                  Expanded(child: CardView(card: card, isUpright: isUpright)),
                  const SizedBox(height: 20),
                  if (_commentFuture != null)
                    FutureBuilder<String>(
                      future: _commentFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const CircularProgressIndicator();
                        }
                        return Text(
                          snapshot.hasData
                              ? snapshot.data!
                              : 'Yorum yüklenemedi.',
                          style: const TextStyle(
                              fontSize: 18, color: Colors.white),
                          textAlign: TextAlign.center,
                        );
                      },
                    )
                  else
                    const Text(
                      'Yorum henüz hazırlanmadı.',
                      style: TextStyle(fontSize: 18, color: Colors.white),
                      textAlign: TextAlign.center,
                    )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
