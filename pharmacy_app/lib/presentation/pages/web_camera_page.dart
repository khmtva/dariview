import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../providers/medicine_provider.dart';
import '../../core/theme/app_theme.dart';
import 'medicine_detail_page.dart';

/// Экран для съёмки фото лекарства через веб-камеру (Flutter Web)
class WebCameraPage extends StatefulWidget {
  const WebCameraPage({super.key});

  @override
  State<WebCameraPage> createState() => _WebCameraPageState();
}

class _WebCameraPageState extends State<WebCameraPage> {
  CameraController? _controller;
  Future<void>? _initFuture;
  bool _isProcessing = false;

  // Рамка для выделения области сканирования
  Rect _scanRect = const Rect.fromLTWH(0.2, 0.3, 0.6, 0.2);
  bool _isDragging = false;
  bool _isResizing = false;
  Offset? _dragStart;
  Rect? _initialRect;

  // Адаптивная рамка
  bool _isAdaptiveMode = true;
  Timer? _adaptiveTimer;

  @override
  void initState() {
    super.initState();
    _initFuture = _initCamera();
    _startAdaptiveMode();
  }

  @override
  void dispose() {
    _adaptiveTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _startAdaptiveMode() {
    if (!_isAdaptiveMode) return;

    _adaptiveTimer = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (_controller != null &&
          _controller!.value.isInitialized &&
          !_isProcessing) {
        await _updateAdaptiveFrame();
      }
    });
  }

  Future<void> _updateAdaptiveFrame() async {
    try {
      final image = await _controller!.takePicture();
      final bytes = await image.readAsBytes();
      // В вебе XFile не имеет метода delete
      // await image.delete();

      // Декодируем изображение
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final uiImage = frame.image;

      // Получаем размеры
      final imageSize = Size(
        uiImage.width.toDouble(),
        uiImage.height.toDouble(),
      );

      // Конвертируем в формат для обработки
      final byteData = await uiImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) return;

      final imageBytes = byteData.buffer.asUint8List();
      final imgImage = img.Image.fromBytes(
        width: uiImage.width,
        height: uiImage.height,
        bytes: imageBytes.buffer,
        format: img.Format.uint8,
        numChannels: 4,
      );

      // Определяем область с текстом (упрощенная версия)
      final textRect = _detectTextRegion(imgImage, imageSize);

      print('DEBUG: Text detection result: $textRect');
      print('DEBUG: Image size: ${imgImage.width}x${imgImage.height}');

      if (textRect != null) {
        setState(() {
          // Добавляем небольшие отступы вокруг текста
          _scanRect = Rect.fromLTRB(
            (textRect.left - 0.02).clamp(0.05, 0.8),
            (textRect.top - 0.02).clamp(0.05, 0.8),
            (textRect.right + 0.02).clamp(0.2, 0.95),
            (textRect.bottom + 0.02).clamp(0.1, 0.5),
          );
          print('DEBUG: Updated scan rect: $_scanRect');
        });
      } else {
        print('DEBUG: No text detected');
        // Временно покажем всю область как тест
        setState(() {
          _scanRect = const Rect.fromLTRB(0.1, 0.1, 0.9, 0.9);
          print('DEBUG: Using fallback full area rect: $_scanRect');
        });
      }
    } catch (e) {
      // Игнорируем ошибки в адаптивном режиме
      print('Adaptive frame error: $e');
    }
  }

  Rect? _detectTextRegion(img.Image image, Size imageSize) {
    // Улучшенный алгоритм детекции текста
    try {
      // 1. Конвертируем в градации серого
      final gray = img.grayscale(image);

      // 2. Увеличиваем контрастность
      final contrast = img.adjustColor(gray, contrast: 1.5, brightness: -10);

      // 3. Простая бинаризация
      final threshold = 100;
      final binary = img.Image(width: image.width, height: image.height);

      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          final pixel = contrast.getPixel(x, y);
          final brightness = img.getLuminance(pixel);
          final binaryPixel = brightness < threshold ? 0 : 255;
          binary.setPixel(
            x,
            y,
            img.ColorRgb8(binaryPixel, binaryPixel, binaryPixel),
          );
        }
      }

      // 4. Ищем темные области (текст)
      List<Map<String, dynamic>> textRegions = [];
      final minRegionSize = 50; // минимальный размер области

      // Проходим по изображению и ищем связанные темные пиксели
      final visited = List.generate(
        image.height,
        (_) => List.filled(image.width, false),
      );

      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          if (visited[y][x]) continue;

          final pixel = binary.getPixel(x, y);
          final brightness = img.getLuminance(pixel);

          // Если это темный пиксель (текст)
          if (brightness < 50) {
            final region = _findConnectedRegion(binary, x, y, visited, 50);
            if (region['pixelCount'] >= minRegionSize) {
              textRegions.add(region);
            }
          }
        }
      }

      print('DEBUG: Found ${textRegions.length} text regions');

      if (textRegions.isEmpty) {
        print('DEBUG: No text regions found');
        return null;
      }

      // Объединяем все текстовые области
      int minX = image.width;
      int minY = image.height;
      int maxX = 0;
      int maxY = 0;

      for (final region in textRegions) {
        minX = (region['minX'] as int) < minX ? region['minX'] as int : minX;
        minY = (region['minY'] as int) < minY ? region['minY'] as int : minY;
        maxX = (region['maxX'] as int) > maxX ? region['maxX'] as int : maxX;
        maxY = (region['maxY'] as int) > maxY ? region['maxY'] as int : maxY;
      }

      // Добавляем отступы
      final padding = 30;
      minX = (minX - padding).clamp(0, image.width - 1);
      minY = (minY - padding).clamp(0, image.height - 1);
      maxX = (maxX + padding).clamp(0, image.width - 1);
      maxY = (maxY + padding).clamp(0, image.height - 1);

      final rect = Rect.fromLTRB(
        minX / image.width,
        minY / image.height,
        maxX / image.width,
        maxY / image.height,
      );

      print('DEBUG: Text regions bounds: ($minX, $minY) to ($maxX, $maxY)');
      print('DEBUG: Final adaptive rect: $rect');

      return rect;
    } catch (e) {
      print('DEBUG: Enhanced detection error: $e');
      return null;
    }
  }

  Map<String, dynamic> _findConnectedRegion(
    img.Image image,
    int startX,
    int startY,
    List<List<bool>> visited,
    int threshold,
  ) {
    final List<int> queueX = [startX];
    final List<int> queueY = [startY];

    int minX = startX, maxX = startX;
    int minY = startY, maxY = startY;
    int pixelCount = 0;

    while (queueX.isNotEmpty) {
      final x = queueX.removeLast();
      final y = queueY.removeLast();

      if (x < 0 ||
          x >= image.width ||
          y < 0 ||
          y >= image.height ||
          visited[y][x]) {
        continue;
      }

      final pixel = image.getPixel(x, y);
      final brightness = img.getLuminance(pixel);

      if (brightness >= threshold) {
        continue;
      }

      visited[y][x] = true;
      pixelCount++;

      minX = x < minX ? x : minX;
      maxX = x > maxX ? x : maxX;
      minY = y < minY ? y : minY;
      maxY = y > maxY ? y : maxY;

      // Добавляем соседние пиксели в очередь
      queueX.addAll([x - 1, x + 1, x, x]);
      queueY.addAll([y, y, y - 1, y + 1]);
    }

    return {
      'minX': minX,
      'maxX': maxX,
      'minY': minY,
      'maxY': maxY,
      'pixelCount': pixelCount,
    };
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw Exception('Нет доступных камер');
    }

    final controller = CameraController(
      cameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    _controller = controller;
    await controller.initialize();
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _captureAndRecognize() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final provider = context.read<MedicineProvider>();
      final XFile file = await _controller!.takePicture();

      // Читаем байты полного изображения
      final fullBytes = await file.readAsBytes();

      // Обрезаем по рамке
      final croppedBytes = await _cropImage(fullBytes);

      final success = await provider.recognizeMedicine(
        file.path,
        bytes: croppedBytes,
        fileName: 'web_capture_cropped.jpg',
      );
      if (!mounted) return;

      if (success) {
        final medicine = provider.recognizedMedicine;
        if (medicine != null) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => MedicineDetailPage(medicineId: medicine.id),
            ),
          );
        }
      } else {
        await _showErrorDialog(
          context,
          provider.error ?? 'Не удалось распознать лекарство',
        );
      }
    } catch (e) {
      if (!mounted) return;
      await _showErrorDialog(context, 'Ошибка камеры: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final provider = context.read<MedicineProvider>();
      final ImagePicker picker = ImagePicker();
      final XFile? file = await picker.pickImage(source: ImageSource.gallery);

      if (file == null) {
        setState(() {
          _isProcessing = false;
        });
        return;
      }

      // Читаем байты изображения
      final fullBytes = await file.readAsBytes();

      // Анализируем изображение для адаптивной рамки
      await _analyzeImageForAdaptiveFrame(fullBytes);

      // Обрезаем по рамке
      final croppedBytes = await _cropImage(fullBytes);

      final success = await provider.recognizeMedicine(
        file.path,
        bytes: croppedBytes,
        fileName: 'gallery_capture_cropped.jpg',
      );
      if (!mounted) return;

      if (success) {
        final medicine = provider.recognizedMedicine;
        if (medicine != null) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => MedicineDetailPage(medicineId: medicine.id),
            ),
          );
        }
      } else {
        await _showErrorDialog(
          context,
          provider.error ?? 'Не удалось распознать лекарство',
        );
      }
    } catch (e) {
      if (!mounted) return;
      await _showErrorDialog(context, 'Ошибка выбора фото: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _analyzeImageForAdaptiveFrame(Uint8List bytes) async {
    if (!_isAdaptiveMode) return;

    try {
      // Декодируем изображение
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final uiImage = frame.image;

      // Получаем размеры
      final imageSize = Size(
        uiImage.width.toDouble(),
        uiImage.height.toDouble(),
      );

      // Конвертируем в формат для обработки
      final byteData = await uiImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) return;

      final imageBytes = byteData.buffer.asUint8List();
      final imgImage = img.Image.fromBytes(
        width: uiImage.width,
        height: uiImage.height,
        bytes: imageBytes.buffer,
        format: img.Format.uint8,
        numChannels: 4,
      );

      // Определяем область с текстом
      final textRect = _detectTextRegion(imgImage, imageSize);

      print('DEBUG: Gallery image analysis result: $textRect');

      if (textRect != null) {
        setState(() {
          // Добавляем небольшие отступы вокруг текста
          _scanRect = Rect.fromLTRB(
            (textRect.left - 0.02).clamp(0.05, 0.8),
            (textRect.top - 0.02).clamp(0.05, 0.8),
            (textRect.right + 0.02).clamp(0.2, 0.95),
            (textRect.bottom + 0.02).clamp(0.1, 0.5),
          );
          print('DEBUG: Updated scan rect from gallery: $_scanRect');
        });
      } else {
        print('DEBUG: No text detected in gallery image');
      }
    } catch (e) {
      print('Gallery image analysis error: $e');
    }
  }

  Future<Uint8List> _cropImage(Uint8List fullBytes) async {
    final originalImage = img.decodeImage(fullBytes);
    if (originalImage == null) return fullBytes;

    // Получаем размеры изображения
    final imgWidth = originalImage.width;
    final imgHeight = originalImage.height;

    // Конвертируем относительные координаты рамки в пиксели
    final cropX = (_scanRect.left * imgWidth).round();
    final cropY = (_scanRect.top * imgHeight).round();
    final cropWidth = (_scanRect.width * imgWidth).round();
    final cropHeight = (_scanRect.height * imgHeight).round();

    // Обрезаем изображение
    final cropped = img.copyCrop(
      originalImage,
      x: cropX,
      y: cropY,
      width: cropWidth,
      height: cropHeight,
    );

    // Конвертируем обратно в байты
    return Uint8List.fromList(img.encodeJpg(cropped, quality: 90));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сканирование через веб-камеру'),
        actions: [
          IconButton(
            onPressed: _isProcessing ? null : _pickImageFromGallery,
            icon: const Icon(Icons.photo_library_outlined),
            tooltip: 'Выбрать из галереи',
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || _controller == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Не удалось инициализировать камеру. Проверьте разрешения браузера.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            );
          }

          return Stack(
            children: [
              // Камера превью
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: CameraPreview(_controller!),
                  ),
                ),
              ),
              // Оверлей с рамкой
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _buildScanOverlay(),
                ),
              ),
              // Кнопка снизу
              Positioned(
                left: 0,
                right: 0,
                bottom: 24,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Переключатель адаптивного режима
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isAdaptiveMode
                                ? Icons.auto_awesome
                                : Icons.crop_free,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isAdaptiveMode ? 'Авто-рамка' : 'Ручная рамка',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                          Switch(
                            value: _isAdaptiveMode,
                            onChanged: (value) {
                              setState(() {
                                _isAdaptiveMode = value;
                                if (value) {
                                  _startAdaptiveMode();
                                } else {
                                  _adaptiveTimer?.cancel();
                                }
                              });
                            },
                            activeColor: AppTheme.primaryTeal,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _isProcessing ? null : _captureAndRecognize,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(
                        _isProcessing
                            ? 'Распознаём...'
                            : 'Сделать снимок и распознать',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryTeal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isAdaptiveMode
                          ? 'Рамка автоматически подстраивается под текст. Выберите фото из галереи для тестирования.'
                          : 'Убедитесь, что название препарата чётко видно в рамке',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScanOverlay() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final scanRect = Rect.fromLTWH(
          _scanRect.left * size.width,
          _scanRect.top * size.height,
          _scanRect.width * size.width,
          _scanRect.height * size.height,
        );

        return GestureDetector(
          onPanStart: (details) {
            // В адаптивном режиме отключаем ручное управление
            if (_isAdaptiveMode) return;

            final localPos = details.localPosition;
            // Проверяем, попали ли в рамку или в углы для изменения размера
            if (_isNearCorner(localPos, scanRect, size)) {
              _isResizing = true;
            } else if (scanRect.contains(localPos)) {
              _isDragging = true;
              _dragStart = localPos - Offset(scanRect.left, scanRect.top);
              _initialRect = _scanRect;
            }
          },
          onPanUpdate: (details) {
            // В адаптивном режиме отключаем ручное управление
            if (_isAdaptiveMode) return;

            final localPos = details.localPosition;
            if (_isDragging && _dragStart != null && _initialRect != null) {
              // Перемещение рамки
              final newOffset = localPos - _dragStart!;
              final newRect = Rect.fromLTWH(
                newOffset.dx / size.width,
                newOffset.dy / size.height,
                _initialRect!.width,
                _initialRect!.height,
              );
              setState(() {
                _scanRect = _clampRect(newRect);
              });
            } else if (_isResizing && _initialRect != null) {
              // Изменение размера рамки
              final newRect = Rect.fromLTWH(
                _initialRect!.left,
                _initialRect!.top,
                (localPos.dx / size.width) - _initialRect!.left,
                (localPos.dy / size.height) - _initialRect!.top,
              );
              setState(() {
                _scanRect = _clampRect(newRect);
              });
            }
          },
          onPanEnd: (_) {
            _isDragging = false;
            _isResizing = false;
            _dragStart = null;
            _initialRect = null;
          },
          child: Stack(
            children: [
              // Полупрозрачный фон
              Container(
                decoration: BoxDecoration(color: Colors.black.withOpacity(0.4)),
              ),
              // Прозрачное окно (рамка)
              Positioned.fromRect(
                rect: scanRect,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _isAdaptiveMode
                          ? Colors.orange
                          : AppTheme.primaryTeal,
                      width: _isAdaptiveMode ? 3 : 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: _isAdaptiveMode
                        ? [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.3),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Stack(
                    children: [
                      // Индикатор адаптивного режима
                      if (_isAdaptiveMode)
                        Positioned(
                          top: -25,
                          left: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'АВТО',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      // Угловые маркеры для изменения размера (только в ручном режиме)
                      if (!_isAdaptiveMode) ...[
                        Positioned(
                          top: 0,
                          left: 0,
                          child: _buildCornerMarker(),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: _buildCornerMarker(),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          child: _buildCornerMarker(),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: _buildCornerMarker(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCornerMarker() {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: AppTheme.primaryTeal,
        shape: BoxShape.circle,
      ),
    );
  }

  bool _isNearCorner(Offset pos, Rect rect, Size size) {
    const threshold = 20.0;
    final corners = [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ];
    return corners.any((corner) => (pos - corner).distance < threshold);
  }

  Rect _clampRect(Rect rect) {
    // Ограничиваем рамку в пределах 0.05..0.95
    final clamped = Rect.fromLTRB(
      rect.left.clamp(0.05, 0.95 - rect.width),
      rect.top.clamp(0.05, 0.95 - rect.height),
      rect.width.clamp(0.1, 0.9),
      rect.height.clamp(0.05, 0.5),
    );
    return clamped;
  }
}

Future<void> _showErrorDialog(BuildContext context, String message) async {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Ошибка камеры'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      );
    },
  );
}
