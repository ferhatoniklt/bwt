import 'dart:math';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:lottie/lottie.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/chat_service.dart';
import '../services/tarot_service.dart';

class PentagramResultScreen extends StatefulWidget {
  static const routeName = '/pentagram_result';

  const PentagramResultScreen({super.key});

  @override
  State<PentagramResultScreen> createState() => _PentagramResultScreenState();
}

class _PentagramResultScreenState extends State<PentagramResultScreen>
    with SingleTickerProviderStateMixin {
  final FlutterTts _flutterTts = FlutterTts();
  late AnimationController _controller;
  Future<String>? _commentFuture;
  String? _commentText;

  final List<String> positions = ['Ruh', 'Su', 'Ateş', 'Hava', 'Toprak'];
  final GlobalKey _repaintBoundaryKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    final spread = context.read<TarotService>().spreadCards;
    final chat = ChatService();

    final cardsAsMap = spread
        .map((card) => {
              'name': card.name,
              'uprightMeaning': card.uprightMeaning,
              'reversedMeaning': card.reversedMeaning,
            })
        .toList();

    _commentFuture = chat.getPentagramComment(cards: cardsAsMap);
  }

  @override
  void dispose() {
    _controller.dispose();
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _speak(String text) async {
    await _flutterTts.setLanguage("tr-TR");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.speak(text);
  }

  List<Widget> _buildDetailedSections(String comment) {
    final regex =
        RegExp(r'(Ruh:|Su:|Ateş:|Hava:|Toprak:)', caseSensitive: false);
    final splitIndices = <int>[];
    final matches = regex.allMatches(comment);
    for (final m in matches) {
      splitIndices.add(m.start);
    }

    if (splitIndices.length < 2) {
      return [
        Text(comment,
            style: const TextStyle(
                color: Colors.white70, fontSize: 16, height: 1.4),
            textAlign: TextAlign.justify)
      ];
    }

    final sections = <String>[];
    for (int i = 0; i < splitIndices.length; i++) {
      final start = splitIndices[i];
      final end =
          i + 1 < splitIndices.length ? splitIndices[i + 1] : comment.length;
      sections.add(comment.substring(start, end).trim());
    }

    return sections
        .map((section) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                section,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 16, height: 1.4),
                textAlign: TextAlign.justify,
              ),
            ))
        .toList();
  }

  Future<Uint8List?> _capturePng() async {
    try {
      RenderRepaintBoundary? boundary = _repaintBoundaryKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      print("Ekran görüntüsü alınamadı: $e");
      return null;
    }
  }

  Future<String> _writeImageToFile(Uint8List bytes) async {
    final directory = await getTemporaryDirectory();
    final imagePath = '${directory.path}/pentagram_share.png';
    final file = File(imagePath);
    await file.writeAsBytes(bytes);
    return imagePath;
  }

  Future<void> _shareText(String platform) async {
    if (_commentText == null) return;
    String text = _commentText!;
    if (platform == 'WhatsApp') {
      await Share.share(text, subject: 'Pentagram Açılımı Yorumu');
    } else if (platform == 'Instagram') {
      await _shareImage(platform);
    }
  }

  Future<void> _shareImage(String platform) async {
    Uint8List? pngBytes = await _capturePng();
    if (pngBytes == null) return;
    final imagePath = await _writeImageToFile(pngBytes);
    await Share.shareXFiles([XFile(imagePath)],
        text: 'Pentagram Açılımı Yorumu');
  }

  void _showShareOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black87,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: Icon(Icons.chat, color: Colors.greenAccent),
                title: const Text('WhatsApp ile Metin Paylaş',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _shareText('WhatsApp');
                },
              ),
              ListTile(
                leading: const Icon(Icons.image, color: Colors.purpleAccent),
                title: const Text('WhatsApp ile Görsel Paylaş',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _shareImage('WhatsApp');
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: Colors.pinkAccent),
                title: const Text('Instagram ile Görsel Paylaş',
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _shareImage('Instagram');
                },
              ),
              ListTile(
                leading: const Icon(Icons.close, color: Colors.white),
                title: const Text('İptal',
                    style: TextStyle(color: Colors.white70)),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final spread = context.watch<TarotService>().spreadCards;
    final size = MediaQuery.of(context).size;

    if (spread.length != 5) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
            child: Text("5 kart seçilmedi",
                style: TextStyle(color: Colors.redAccent))),
      );
    }

    final center = Offset(size.width / 2, size.width / 1.9);
    final radius = size.width * 0.28;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("Pentagram Açılımı"),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/animations/bgs.jpg',
              fit: BoxFit.cover,
            ),
          ),
          RepaintBoundary(
            key: _repaintBoundaryKey,
            child: FutureBuilder<String>(
              future: _commentFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done &&
                    snapshot.hasData) {
                  _commentText = snapshot.data!;
                }

                return LayoutBuilder(builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: size.width * 1.5,
                              width: double.infinity,
                              child: Stack(
                                children: [
                                  CustomPaint(
                                    size: Size.infinite,
                                    painter: PentagramPainter(
                                        center: center, radius: radius),
                                  ),
                                  AnimatedBuilder(
                                    animation: _controller,
                                    builder: (_, __) {
                                      return Stack(
                                        children: List.generate(5, (i) {
                                          final angle = 2 * pi * i / 5 - pi / 2;
                                          final cardX = center.dx +
                                              radius * cos(angle) -
                                              40;
                                          final cardY = center.dy +
                                              radius * sin(angle) -
                                              60;

                                          return Positioned(
                                            left: cardX,
                                            top: cardY,
                                            child: Column(
                                              children: [
                                                Text(
                                                  positions[i],
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16),
                                                ),
                                                const SizedBox(height: 4),
                                                Transform(
                                                  alignment: Alignment.center,
                                                  transform: Matrix4.rotationY(
                                                      _controller.value *
                                                          2 *
                                                          pi),
                                                  child: Container(
                                                    width: 80,
                                                    height: 120,
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors
                                                              .cyanAccent
                                                              .withOpacity(0.6),
                                                          blurRadius: 10,
                                                          spreadRadius: 2,
                                                        )
                                                      ],
                                                    ),
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                      child: Image.asset(
                                                        spread[i].imagePath,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            if (snapshot.connectionState ==
                                    ConnectionState.done &&
                                _commentText != null)
                              ElevatedButton.icon(
                                onPressed: () => _speak(_commentText!),
                                icon: const Icon(Icons.volume_up,
                                    color: Colors.black),
                                label: const Text('Sesli Oku',
                                    style: TextStyle(color: Colors.black)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.cyanAccent,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12, horizontal: 24),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            const SizedBox(height: 16),
                            snapshot.connectionState == ConnectionState.waiting
                                ? const Center(
                                    child: Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 48),
                                      child: Text(
                                        "Yorum hazırlanıyor...",
                                        style: TextStyle(
                                            color: Colors.cyanAccent,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: _commentText != null
                                        ? _buildDetailedSections(_commentText!)
                                        : [
                                            const Text(
                                              "Yorum alınamadı.",
                                              style: TextStyle(
                                                  color: Colors.white70),
                                            )
                                          ],
                                  ),
                            const SizedBox(height: 32),
                            if (snapshot.connectionState ==
                                    ConnectionState.done &&
                                _commentText != null)
                              ElevatedButton.icon(
                                onPressed: _showShareOptions,
                                icon: const Icon(Icons.share,
                                    color: Colors.black),
                                label: const Text('Paylaş',
                                    style: TextStyle(color: Colors.black)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.cyanAccent,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12, horizontal: 24),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                  );
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}

class PentagramPainter extends CustomPainter {
  final Offset center;
  final double radius;

  PentagramPainter({required this.center, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = Colors.cyanAccent.withOpacity(0.4)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final points = List.generate(5, (i) {
      final angle = 2 * pi * i / 5 - pi / 2;
      return Offset(
          center.dx + radius * cos(angle), center.dy + radius * sin(angle));
    });

    for (int i = 0; i < 5; i++) {
      canvas.drawLine(points[i], points[(i + 2) % 5], paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
