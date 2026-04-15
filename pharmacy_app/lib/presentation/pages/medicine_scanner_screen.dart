import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../core/constants/app_constants.dart';

/// Экран сканирования — отправляет фото на FastAPI бэкенд (Tesseract OCR).
///
/// Использование:
///   Navigator.push(context, MaterialPageRoute(
///     builder: (_) => MedicineScannerScreen(
///       onTextRecognized: (text) { /* поиск по тексту */ },
///     ),
///   ));
class MedicineScannerScreen extends StatefulWidget {
  final void Function(String recognizedText) onTextRecognized;
  final String apiBaseUrl;

  MedicineScannerScreen({
    super.key,
    required this.onTextRecognized,
    String? apiBaseUrl,
  }) : apiBaseUrl = apiBaseUrl ?? AppConstants.apiBaseUrl;

  @override
  State<MedicineScannerScreen> createState() => _MedicineScannerScreenState();
}

class _MedicineScannerScreenState extends State<MedicineScannerScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isProcessing = false;

  ScanState _scanState = ScanState.ready;
  String _recognizedText = '';
  List<Rect> _textRects = [];
  Rect _scanFrame = Rect.zero;
  bool _frameAdapted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      _cameraController = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() => _isCameraReady = true);
    } catch (e) {
      _setState(ScanState.error);
    }
  }

  // ──────────────────────────────────────────────
  // Сканирование
  // ──────────────────────────────────────────────

  Future<void> _scan() async {
    if (_isProcessing || !_isCameraReady) return;
    _isProcessing = true;
    _setState(ScanState.capturing);

    File? imageFile;
    try {
      final picture = await _cameraController!.takePicture();
      imageFile = File(picture.path);

      _setState(ScanState.processing);

      final result = await _sendToBackend(imageFile);

      if (result == null) {
        _setState(ScanState.error);
        return;
      }

      if (result.text.trim().isEmpty) {
        _setState(ScanState.noText);
        return;
      }

      setState(() {
        _recognizedText = result.text;
        _textRects = result.rects;
        _scanFrame = _buildAdaptiveFrame(result.rects);
        _frameAdapted = result.rects.isNotEmpty;
        _scanState = ScanState.success;
      });
    } catch (e) {
      _setState(ScanState.error);
    } finally {
      imageFile?.deleteSync();
      _isProcessing = false;
    }
  }

  /// POST /api/v1/medicines/recognize
  ///
  /// Ожидаемый ответ от бэкенда:
  /// {
  ///   "recognized_text": "Бисопролол\n5мг\n...",
  ///   "text_blocks": [
  ///     {"x": 10, "y": 20, "width": 100, "height": 30}
  ///   ]
  /// }
  ///
  /// Если бэкенд сейчас возвращает только { "recognized_text": "..." }
  /// без text_blocks — тоже работает, рамка просто не адаптируется.
  Future<_RecognizeResult?> _sendToBackend(File imageFile) async {
    try {
      final uri = _buildBackendUri('/medicines/recognize');

      final request = http.MultipartRequest('POST', uri);

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
          contentType: MediaType('image', 'jpeg'),
        ),
      );

      final streamed = await request.send().timeout(
        const Duration(seconds: 20),
      );
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode != 200) return null;

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return _RecognizeResult.fromJson(json);
    } on TimeoutException {
      return null;
    } catch (e) {
      return null;
    }
  }

  Uri _buildBackendUri(String endpoint) {
    final baseUri = Uri.parse(widget.apiBaseUrl);
    final allSegments = [
      ...baseUri.pathSegments.where((segment) => segment.isNotEmpty),
      ...endpoint.split('/').where((segment) => segment.isNotEmpty),
    ];
    return baseUri.replace(pathSegments: allSegments);
  }

  /// Строит адаптивную рамку по координатам блоков текста от Tesseract.
  Rect _buildAdaptiveFrame(List<Rect> rects) {
    if (rects.isEmpty) return _defaultFrame();

    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = double.negativeInfinity;
    double maxY = double.negativeInfinity;

    for (final r in rects) {
      if (r.left < minX) minX = r.left;
      if (r.top < minY) minY = r.top;
      if (r.right > maxX) maxX = r.right;
      if (r.bottom > maxY) maxY = r.bottom;
    }

    const padding = 20.0;
    return Rect.fromLTRB(
      (minX - padding).clamp(0, double.infinity),
      (minY - padding).clamp(0, double.infinity),
      maxX + padding,
      maxY + padding,
    );
  }

  Rect _defaultFrame() {
    final size = MediaQuery.of(context).size;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.40),
      width: size.width * 0.78,
      height: size.height * 0.20,
    );
  }

  void _setState(ScanState state) {
    if (!mounted) return;
    setState(() => _scanState = state);
  }

  void _reset() {
    setState(() {
      _scanState = ScanState.ready;
      _recognizedText = '';
      _textRects = [];
      _frameAdapted = false;
    });
  }

  void _confirm() {
    if (_recognizedText.trim().isEmpty) return;
    widget.onTextRecognized(_recognizedText.trim());
    Navigator.pop(context);
  }

  // ──────────────────────────────────────────────
  // UI
  // ──────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final frame = _frameAdapted ? _scanFrame : _defaultFrame();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Камера
          if (_isCameraReady && _cameraController != null)
            Positioned.fill(child: CameraPreview(_cameraController!))
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),

          // Оверлей + рамка
          if (_isCameraReady)
            Positioned.fill(
              child: CustomPaint(
                painter: _OverlayPainter(
                  scanRect: frame,
                  frameColor: _frameColor,
                  textRects: _textRects,
                  showTextRects: _scanState == ScanState.success,
                ),
              ),
            ),

          // Верхний бар
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  _iconBtn(
                    Icons.arrow_back_ios_new,
                    () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  const Text(
                    'Сканер',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  _iconBtn(Icons.flash_on, _toggleFlash),
                ],
              ),
            ),
          ),

          // Подсказка
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.of(context).size.height * 0.18,
            child: Center(child: _ScanHint(state: _scanState)),
          ),

          // Нижняя панель
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomPanel(
              scanState: _scanState,
              recognizedText: _recognizedText,
              onScan: _scan,
              onReset: _reset,
              onConfirm: _confirm,
            ),
          ),
        ],
      ),
    );
  }

  Color get _frameColor => switch (_scanState) {
    ScanState.success => const Color(0xFF00E676),
    ScanState.error => Colors.redAccent,
    ScanState.noText => Colors.orangeAccent,
    ScanState.processing => Colors.amberAccent,
    ScanState.capturing => Colors.amberAccent,
    ScanState.ready => Colors.white70,
  };

  Future<void> _toggleFlash() async {
    if (_cameraController == null) return;
    final cur = _cameraController!.value.flashMode;
    await _cameraController!.setFlashMode(
      cur == FlashMode.off ? FlashMode.torch : FlashMode.off,
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    ),
  );
}

// ──────────────────────────────────────────────
// Painter
// ──────────────────────────────────────────────

class _OverlayPainter extends CustomPainter {
  final Rect scanRect;
  final Color frameColor;
  final List<Rect> textRects;
  final bool showTextRects;

  const _OverlayPainter({
    required this.scanRect,
    required this.frameColor,
    required this.textRects,
    required this.showTextRects,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Затемнение
    canvas.drawPath(
      Path()
        ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
        ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(14)))
        ..fillType = PathFillType.evenOdd,
      Paint()..color = Colors.black.withOpacity(0.52),
    );

    // Внутренняя сетка-гайд (полупрозрачная)
    _drawGuideGrid(canvas, scanRect);

    // Рамка
    canvas.drawRRect(
      RRect.fromRectAndRadius(scanRect, const Radius.circular(14)),
      Paint()
        ..color = frameColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Уголки
    _drawCorners(canvas, scanRect, frameColor);

    // Подсказки по углам рамки
    _drawCornerHints(canvas, scanRect);

    // Блоки текста
    if (showTextRects) {
      for (final r in textRects) {
        final rr = RRect.fromRectAndRadius(r, const Radius.circular(4));
        canvas.drawRRect(
          rr,
          Paint()..color = Colors.greenAccent.withOpacity(0.22),
        );
        canvas.drawRRect(
          rr,
          Paint()
            ..color = Colors.greenAccent.withOpacity(0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  void _drawGuideGrid(Canvas canvas, Rect r) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 1;

    // Вертикальные линии (золотое сечение)
    final x1 = r.left + r.width * 0.33;
    final x2 = r.left + r.width * 0.67;
    canvas.drawLine(Offset(x1, r.top), Offset(x1, r.bottom), paint);
    canvas.drawLine(Offset(x2, r.top), Offset(x2, r.bottom), paint);

    // Горизонтальные линии
    final y1 = r.top + r.height * 0.33;
    final y2 = r.top + r.height * 0.67;
    canvas.drawLine(Offset(r.left, y1), Offset(r.right, y1), paint);
    canvas.drawLine(Offset(r.left, y2), Offset(r.right, y2), paint);

    // Центральная точка
    final center = r.center;
    canvas.drawCircle(
      center,
      4,
      Paint()..color = Colors.white.withOpacity(0.15),
    );
    canvas.drawCircle(
      center,
      20,
      Paint()
        ..color = Colors.white.withOpacity(0.05)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  void _drawCornerHints(Canvas canvas, Rect r) {
    final textStyle = TextStyle(
      color: Colors.white.withOpacity(0.5),
      fontSize: 11,
      fontWeight: FontWeight.w500,
    );
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    // Верхняя подсказка
    textPainter.text = TextSpan(
      text: 'Поместите упаковку в рамку',
      style: textStyle,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(r.center.dx - textPainter.width / 2, r.top + 12),
    );

    // Нижняя подсказка (стрелки внутрь)
    final arrowPaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    const arrowSize = 12.0;
    final bottomY = r.bottom - 20;

    // Левая стрелка (внутрь)
    canvas.drawLine(
      Offset(r.left + 30, bottomY - arrowSize),
      Offset(r.left + 30 + arrowSize, bottomY),
      arrowPaint,
    );
    canvas.drawLine(
      Offset(r.left + 30, bottomY + arrowSize),
      Offset(r.left + 30 + arrowSize, bottomY),
      arrowPaint,
    );

    // Правая стрелка (внутрь)
    canvas.drawLine(
      Offset(r.right - 30, bottomY - arrowSize),
      Offset(r.right - 30 - arrowSize, bottomY),
      arrowPaint,
    );
    canvas.drawLine(
      Offset(r.right - 30, bottomY + arrowSize),
      Offset(r.right - 30 - arrowSize, bottomY),
      arrowPaint,
    );

    // Текст между стрелками
    textPainter.text = TextSpan(
      text: 'Текст должен быть читаемым',
      style: textStyle.copyWith(fontSize: 10),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(r.center.dx - textPainter.width / 2, bottomY - 6),
    );
  }

  void _drawCorners(Canvas canvas, Rect r, Color color) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const l = 22.0;
    for (final pair in [
      [r.topLeft, r.topLeft + const Offset(l, 0)],
      [r.topLeft, r.topLeft + const Offset(0, l)],
      [r.topRight, r.topRight + const Offset(-l, 0)],
      [r.topRight, r.topRight + const Offset(0, l)],
      [r.bottomLeft, r.bottomLeft + const Offset(l, 0)],
      [r.bottomLeft, r.bottomLeft + const Offset(0, -l)],
      [r.bottomRight, r.bottomRight + const Offset(-l, 0)],
      [r.bottomRight, r.bottomRight + const Offset(0, -l)],
    ]) {
      canvas.drawLine(pair[0] as Offset, pair[1] as Offset, p);
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.scanRect != scanRect ||
      old.frameColor != frameColor ||
      old.showTextRects != showTextRects;
}

// ──────────────────────────────────────────────
// Нижняя панель
// ──────────────────────────────────────────────

class _BottomPanel extends StatelessWidget {
  final ScanState scanState;
  final String recognizedText;
  final VoidCallback onScan;
  final VoidCallback onReset;
  final VoidCallback onConfirm;

  const _BottomPanel({
    required this.scanState,
    required this.recognizedText,
    required this.onScan,
    required this.onReset,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final hasText = recognizedText.trim().isNotEmpty;
    final isLoading =
        scanState == ScanState.capturing || scanState == ScanState.processing;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF0111111),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),

          if (hasText) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                recognizedText.length > 160
                    ? '${recognizedText.substring(0, 160)}...'
                    : recognizedText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.5,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (scanState == ScanState.success)
            Row(
              children: [
                Expanded(
                  child: _outlineBtn('Повторить', Icons.refresh, onReset),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: _primaryBtn(
                    'Найти лекарство',
                    Icons.search,
                    onConfirm,
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: isLoading
                  ? _loadingBtn(
                      scanState == ScanState.capturing
                          ? 'Снимаем...'
                          : 'Распознаём...',
                    )
                  : _primaryBtn('Сканировать', Icons.camera_alt, onScan),
            ),
        ],
      ),
    );
  }

  Widget _primaryBtn(String label, IconData icon, VoidCallback onTap) =>
      ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2196F3),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

  Widget _outlineBtn(String label, IconData icon, VoidCallback onTap) =>
      OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Colors.white30),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );

  Widget _loadingBtn(String label) => ElevatedButton.icon(
    onPressed: null,
    icon: const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white38),
    ),
    label: Text(label),
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.white10,
      foregroundColor: Colors.white38,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

// ──────────────────────────────────────────────
// Подсказка над рамкой
// ──────────────────────────────────────────────

class _ScanHint extends StatelessWidget {
  final ScanState state;
  const _ScanHint({required this.state});

  @override
  Widget build(BuildContext context) {
    final (icon, text, color) = switch (state) {
      ScanState.success => (
        Icons.check_circle_outline,
        'Текст найден',
        const Color(0xFF00E676),
      ),
      ScanState.noText => (
        Icons.search_off,
        'Текст не найден',
        Colors.orangeAccent,
      ),
      ScanState.error => (
        Icons.error_outline,
        'Ошибка сервера',
        Colors.redAccent,
      ),
      ScanState.processing => (
        Icons.hourglass_top,
        'Обработка...',
        Colors.amberAccent,
      ),
      ScanState.capturing => (
        Icons.camera_alt,
        'Снимаем...',
        Colors.amberAccent,
      ),
      ScanState.ready => (
        Icons.crop_free,
        'Наведите на упаковку',
        Colors.white60,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(color: color, fontSize: 13)),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Модели
// ──────────────────────────────────────────────

enum ScanState { ready, capturing, processing, success, noText, error }

class _RecognizeResult {
  final String text;
  final List<Rect> rects;
  _RecognizeResult({required this.text, required this.rects});

  factory _RecognizeResult.fromJson(Map<String, dynamic> json) {
    // Новый формат: {medicine: {...}, confidence: 0.9, processing_time: 1.2}
    if (json.containsKey('medicine')) {
      final medicine = json['medicine'] as Map<String, dynamic>;
      final name = medicine['name'] as String? ?? '';
      return _RecognizeResult(text: name, rects: []);
    }
    // Старый формат: {recognized_text: "...", text_blocks: [...]}
    final text = json['recognized_text'] as String? ?? '';
    return _RecognizeResult(text: text, rects: []);
  }
}
