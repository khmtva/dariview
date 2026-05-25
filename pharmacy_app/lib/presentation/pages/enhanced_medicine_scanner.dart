import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/medicine_provider.dart';
import '../../core/theme/hims_theme.dart';
import '../../core/constants/app_constants.dart';
 
enum ScanState { ready, capturing, processing, success, noText, error }
 
enum ScannerMode { camera, gallery }
 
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
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isProcessing = false;
  ScannerMode _scannerMode = ScannerMode.camera;
  final ImagePicker _imagePicker = ImagePicker();
 
  ScanState _scanState = ScanState.ready;
  String _recognizedText = '';
  List<Rect> _textRects = [];
  String? _selectedImagePath;
  Uint8List? _selectedImageBytes;
 
  // Переменные для текстового поиска
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchMode = false;
  List<dynamic> _searchResults = [];
  bool _isSearching = false;
 
  Rect? _targetFrame;
  late AnimationController _animCtrl;
  Animation<Rect?>? _frameAnim;
 
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    // Не инициализируем камеру сразу - ждем нажатия кнопки
  }
 
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animCtrl.dispose();
    _cameraController?.dispose();
    super.dispose();
  }
 
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive && _cameraController != null) {
      _cameraController!.dispose();
      _cameraController = null;
      if (mounted) {
        setState(() => _isCameraReady = false);
      }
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
      _setScanState(ScanState.error);
    }
  }
 
  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );
 
      if (image != null) {
        if (kIsWeb) {
          // Для веба читаем байты
          final bytes = await image.readAsBytes();
          setState(() {
            _selectedImageBytes = bytes;
            _selectedImagePath = image.name; // Сохраняем только имя для веба
            _scannerMode = ScannerMode.gallery;
            _scanState = ScanState.ready;
            _recognizedText = '';
            _textRects = [];
          });
        } else {
          // Для мобильных устройств сохраняем путь
          setState(() {
            _selectedImagePath = image.path;
            _selectedImageBytes = null;
            _scannerMode = ScannerMode.gallery;
            _scanState = ScanState.ready;
            _recognizedText = '';
            _textRects = [];
          });
        }
      }
    } catch (e) {
      _setScanState(ScanState.error);
    }
  }
 
  Future<void> _scan() async {
    if (_isProcessing) return;
 
    if (_scannerMode == ScannerMode.camera && !_isCameraReady) return;
    if (_scannerMode == ScannerMode.gallery &&
        _selectedImagePath == null &&
        _selectedImageBytes == null)
      return;
 
    _isProcessing = true;
    _setScanState(ScanState.capturing);
 
    File? imageFile;
 
    if (_scannerMode == ScannerMode.camera) {
      try {
        final image = await _cameraController!.takePicture();
        // ✅ Для веба читаем байты, для мобильных — файл
        if (kIsWeb) {
          final bytes = await image.readAsBytes();
          _setScanState(ScanState.processing);
          final result = await _sendImageBytesToBackend(bytes, 'camera.jpg');
          _isProcessing = false;
          if (result == null) {
            _setScanState(ScanState.error);
            return;
          }
          if (result.recognizedText.trim().isEmpty) {
            _setScanState(ScanState.noText);
            return;
          }
          setState(() {
            _recognizedText = result.recognizedText;
            _textRects = [];
          });
          _animateFrameTo(_defaultFrame());
          _setScanState(ScanState.success);
          return;
        } else {
          imageFile = File(image.path);
        }
      } catch (e) {
        _setScanState(ScanState.error);
        _isProcessing = false;
        return;
      }
    } else {
      if (!kIsWeb && _selectedImagePath != null) {
        imageFile = File(_selectedImagePath!);
      } else if (kIsWeb && _selectedImageBytes == null) {
        _setScanState(ScanState.error);
        _isProcessing = false;
        return;
      }
      // Для веба imageFile не нужен, используем байты напрямую
    }
 
    _setScanState(ScanState.processing);
 
    _RecognizeResult? result;
    if (_scannerMode == ScannerMode.camera) {
      result = await _sendToBackend(imageFile!);
    } else {
      if (kIsWeb && _selectedImageBytes != null) {
        result = await _sendImageBytesToBackend(
          _selectedImageBytes!,
          _selectedImagePath ?? 'image.jpg',
        );
      } else {
        result = await _sendToBackend(imageFile!);
      }
    }
 
    _isProcessing = false;
 
    if (result == null) {
      _setScanState(ScanState.error);
      return;
    }
 
    if ((result?.recognizedText ?? '').trim().isEmpty) {
      _setScanState(ScanState.noText);
      return;
    }
 
    setState(() {
      _recognizedText = result?.recognizedText ?? '';
      _textRects = [];
    });
 
    _animateFrameTo(_defaultFrame());
    _setScanState(ScanState.success);
  }
 
  void _animateFrameTo(Rect target) {
    final from = _targetFrame ?? _defaultFrame();
    _targetFrame = target;
 
    _frameAnim = RectTween(
      begin: from,
      end: target,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
 
    _animCtrl
      ..reset()
      ..forward();
  }
 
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
      return _RecognizeResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    }
  }
 
  Future<_RecognizeResult?> _sendImageBytesToBackend(
    Uint8List imageBytes,
    String fileName,
  ) async {
    try {
      final uri = _buildBackendUri('/medicines/recognize-base64');
 
      // Конвертируем байты в base64
      final base64String = base64Encode(imageBytes);
 
      // Создаем JSON тело запроса
      final body = jsonEncode({
        'image': 'data:image/jpeg;base64,$base64String',
      });
 
      final response = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 20));
 
      if (response.statusCode != 200) return null;
      return _RecognizeResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } on TimeoutException {
      return null;
    } catch (_) {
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
 
  void _clearSelectedImage() {
    setState(() {
      _selectedImagePath = null;
      _selectedImageBytes = null;
      _scanState = ScanState.ready;
      _recognizedText = '';
      _textRects = [];
      _targetFrame = null;
      _frameAnim = null;
    });
  }
 
  Rect _buildAdaptiveFrame(List<Rect> rects) {
    if (rects.isEmpty) return _defaultFrame();
 
    final size = MediaQuery.of(context).size;
 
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
 
    const pad = 18.0;
    return Rect.fromLTRB(
      (minX - pad).clamp(8.0, size.width - 8),
      (minY - pad).clamp(8.0, size.height - 8),
      (maxX + pad).clamp(8.0, size.width - 8),
      (maxY + pad).clamp(8.0, size.height - 8),
    );
  }
 
  Rect _defaultFrame() {
    final size = MediaQuery.of(context).size;
    final w = size.width * 0.72;
    final h = size.height * 0.22;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.42),
      width: w,
      height: h,
    );
  }
 
  void _setScanState(ScanState state) {
    if (!mounted) return;
    setState(() => _scanState = state);
  }
 
  void _reset() {
    _animCtrl.reset();
    setState(() {
      _scanState = ScanState.ready;
      _recognizedText = '';
      _textRects = [];
      _targetFrame = null;
      _frameAnim = null;
    });
  }
 
  void _confirm() {
    if (_recognizedText.trim().isEmpty) return;
    widget.onTextRecognized(_recognizedText.trim());
    Navigator.pop(context);
  }
 
  // Метод для текстового поиска
  Future<void> _searchMedicines() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
 
    print('DEBUG: Scanner search for query: "$query"');
    setState(() {
      _isSearching = true;
      _searchResults = [];
    });
 
    try {
      // Используем MedicineProvider для поиска с аналогами
      final provider = Provider.of<MedicineProvider>(context, listen: false);
      await provider.searchMedicines(query);
 
      setState(() {
        // Преобразуем MedicineUiModel в Map для отображения
        _searchResults = provider.searchResults
            .map(
              (medicine) => {
                'name': medicine.name,
                'manufacturer': medicine.manufacturer,
                'price': medicine.price,
                'id': medicine.id,
                'description': medicine.description,
              },
            )
            .toList();
        print('DEBUG: Scanner search results count: ${_searchResults.length}');
      });
    } catch (e) {
      print('DEBUG: Scanner search error: $e');
      setState(() {
        _searchResults = [];
      });
    } finally {
      setState(() {
        _isSearching = false;
      });
    }
  }
 
  void _toggleSearchMode() {
    setState(() {
      _isSearchMode = !_isSearchMode;
      if (!_isSearchMode) {
        _searchController.clear();
        _searchResults = [];
      }
    });
  }
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          // Заголовок с вкладками
          SafeArea(
            child: Container(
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
                  if (_scannerMode == ScannerMode.camera && _isCameraReady)
                    _iconBtn(Icons.flash_on, _toggleFlash)
                  else
                    const SizedBox(width: 40),
                ],
              ),
            ),
          ),
 
          // Вкладки режимов с правильным выделением
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _scannerMode = ScannerMode.camera),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _scannerMode == ScannerMode.camera
                            ? HimsTheme.primaryBlue
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt,
                            color: _scannerMode == ScannerMode.camera
                                ? Colors.white
                                : Colors.white.withOpacity(0.5),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Камера',
                            style: TextStyle(
                              color: _scannerMode == ScannerMode.camera
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.5),
                              fontWeight: _scannerMode == ScannerMode.camera
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _scannerMode = ScannerMode.gallery),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _scannerMode == ScannerMode.gallery
                            ? HimsTheme.primaryBlue
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.photo_library_outlined,
                            color: _scannerMode == ScannerMode.gallery
                                ? Colors.white
                                : Colors.white.withOpacity(0.5),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Галерея',
                            style: TextStyle(
                              color: _scannerMode == ScannerMode.gallery
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.5),
                              fontWeight: _scannerMode == ScannerMode.gallery
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
 
          const SizedBox(height: 16),
 
          // Основная область
          Expanded(child: _buildMainContent()),
 
          // Нижняя панель
          Container(
            decoration: const BoxDecoration(
              color: Color(0xF0111111),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: _BottomPanel(
              scanState: _scanState,
              recognizedText: _recognizedText,
              onScan: _getScanAction(),
              onReset: _reset,
              onConfirm: _confirm,
              isCameraReady: _isCameraReady,
              scannerMode: _scannerMode,
              hasSelectedImage:
                  _selectedImagePath != null || _selectedImageBytes != null,
            ),
          ),
        ],
      ),
    );
  }
 
  Widget _buildMainContent() {
    if (_scannerMode == ScannerMode.camera) {
      return Stack(
        children: [
          if (_isCameraReady &&
              _cameraController != null &&
              _cameraController!.value.isInitialized)
            Positioned.fill(child: CameraPreview(_cameraController!))
          else
            _buildCameraActivationScreen(),
 
          if (_isCameraReady)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _animCtrl,
                builder: (_, __) {
                  final frame = (_frameAnim?.value) ?? _defaultFrame();
                  return CustomPaint(
                    painter: _OverlayPainter(
                      scanRect: frame,
                      frameColor: _frameColor,
                      textRects: _textRects,
                      showTextRects: _scanState == ScanState.success,
                    ),
                  );
                },
              ),
            ),
 
          if (_isCameraReady)
            Positioned(
              left: 0,
              right: 0,
              top: MediaQuery.of(context).size.height * 0.18,
              child: Center(child: _ScanHint(state: _scanState)),
            ),
        ],
      );
    } else {
      return _buildGalleryContent();
    }
  }
 
  Widget _buildGalleryContent() {
    if (_selectedImagePath == null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.photo_library_outlined,
                size: 80,
                color: Colors.white.withOpacity(0.7),
              ),
              const SizedBox(height: 20),
              Text(
                'Нажмите "Выбрать изображение"\nдля загрузки из галереи',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 16,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
    }
 
    return Stack(
      children: [
        Positioned.fill(child: _buildGalleryImage()),
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.3)),
          ),
        ),
        Positioned(
          right: 16,
          top: 16,
          child: GestureDetector(
            onTap: _clearSelectedImage,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(Icons.close, color: Colors.white, size: 20),
              ),
            ),
          ),
        ),
        if (_textRects.isNotEmpty)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _animCtrl,
              builder: (_, __) {
                final frame = (_frameAnim?.value) ?? _defaultFrame();
                return CustomPaint(
                  painter: _OverlayPainter(
                    scanRect: frame,
                    frameColor: _frameColor,
                    textRects: _textRects,
                    showTextRects: _scanState == ScanState.success,
                  ),
                );
              },
            ),
          ),
 
        // Подсказка об управлении изображением
        Positioned(
          left: 16,
          right: 16,
          bottom: 80,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.pan_tool, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Двигайте и масштабируйте изображение, чтобы разместить текст в рамке',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: MediaQuery.of(context).size.height * 0.18,
          child: Center(child: _ScanHint(state: _scanState)),
        ),
      ],
    );
  }
 
  Widget _buildGalleryImage() {
    if (kIsWeb && _selectedImageBytes != null) {
      // Для веба используем интерактивное изображение
      return _InteractiveImage(
        imageBytes: _selectedImageBytes!,
        onImageLoaded: (size) {
          // Можно добавить логику при загрузке изображения
        },
      );
    } else if (!kIsWeb && _selectedImagePath != null) {
      // Для мобильных используем интерактивное изображение
      return _InteractiveImageFile(
        imagePath: _selectedImagePath!,
        onImageLoaded: (size) {
          // Можно добавить логику при загрузке изображения
        },
      );
    } else {
      // Fallback
      return Container(
        color: Colors.black,
        child: const Center(
          child: Text(
            'Ошибка загрузки изображения',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }
  }
 
  VoidCallback _getScanAction() {
    if (_scannerMode == ScannerMode.camera)
      return _isCameraReady ? _scan : _initCamera;
    if (_scannerMode == ScannerMode.gallery)
      return (_selectedImagePath != null || _selectedImageBytes != null)
          ? _scan
          : _pickImageFromGallery;
    return _searchMedicines;
  }
 
  Widget _buildSearchContent() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Введите название лекарства...',
              hintStyle: TextStyle(color: Colors.white60),
              prefixIcon: const Icon(Icons.search, color: Colors.white60),
              suffixIcon: IconButton(
                icon: _isSearching
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send, color: Colors.white),
                onPressed: _isSearching ? null : _searchMedicines,
              ),
              filled: true,
              fillColor: Colors.white10,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onSubmitted: (_) => _searchMedicines(),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _searchResults.isEmpty
                ? Center(
                    child: Text(
                      _isSearching ? 'Ищем...' : 'Ничего не найдено',
                      style: const TextStyle(color: Colors.white60),
                    ),
                  )
                : ListView.builder(
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      final med = _searchResults[index];
                      return ListTile(
                        title: Text(
                          med['name'] ?? '',
                          style: const TextStyle(color: Colors.white),
                        ),
                        subtitle: Text(
                          '${med['price'] ?? 0} ₽',
                          style: const TextStyle(color: HimsTheme.primaryBlue),
                        ),
                        onTap: () {
                          widget.onTextRecognized(med['name']);
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
 
  Widget _buildCameraActivationScreen() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.camera_alt_outlined,
              size: 80,
              color: Colors.white.withOpacity(0.7),
            ),
            const SizedBox(height: 20),
            Text(
              'Нажмите "Включить камеру"\nдля начала сканирования',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
 
  Color get _frameColor => switch (_scanState) {
    ScanState.success => HimsTheme.primaryBlue,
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
    // Усиленное затемнение вне зоны сканирования
    canvas.drawPath(
      Path()
        ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
        ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(14)))
        ..fillType = PathFillType.evenOdd,
      Paint()..color = Colors.black.withOpacity(0.7),
    );

    // Градиентная рамка вокруг зоны
    final borderPaint = Paint()
      ..color = frameColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;
    
    canvas.drawRRect(
      RRect.fromRectAndRadius(scanRect, const Radius.circular(14)),
      borderPaint,
    );

    // Подсветка уголков
    _drawCorners(canvas, scanRect, frameColor);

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
 
class _BottomPanel extends StatelessWidget {
  final ScanState scanState;
  final String recognizedText;
  final VoidCallback onScan;
  final VoidCallback onReset;
  final VoidCallback onConfirm;
  final bool isCameraReady;
  final ScannerMode scannerMode;
  final bool hasSelectedImage;

  const _BottomPanel({
    required this.scanState,
    required this.recognizedText,
    required this.onScan,
    required this.onReset,
    required this.onConfirm,
    this.isCameraReady = false,
    this.scannerMode = ScannerMode.camera,
    this.hasSelectedImage = false,
  });

  // Логика вызова шторки с предварительной загрузкой данных
  void _handleFindMedicine(BuildContext context) async {
    final provider = Provider.of<MedicineProvider>(context, listen: false);
    
    // 1. Сначала запускаем поиск (до открытия шторки), чтобы не было бесконечных циклов
    // Используем только первое слово (бренд), чтобы поиск был точнее
    final searchTerms = recognizedText.split(' ').first;
    await provider.searchMedicines(searchTerms);

    if (!context.mounted) return;

    // 2. Открываем шторку
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1A1A1A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Результаты поиска: $searchTerms',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                child: Consumer<MedicineProvider>(
                  builder: (context, prov, _) {
                    if (prov.isLoading) return const Center(child: CircularProgressIndicator());
                    if (prov.searchResults.isEmpty) return const Center(child: Text('Аналоги не найдены', style: TextStyle(color: Colors.white60)));

                    return ListView.builder(
                      controller: controller,
                      itemCount: prov.searchResults.length,
                      itemBuilder: (context, index) {
                        final med = prov.searchResults[index];
                        return ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: med.imageUrl != null 
                              ? Image.network(
                                  // Исправлено: используем imageUrl вместо image
                                  med.imageUrl!.startsWith('http') ? med.imageUrl! : '${AppConstants.apiBaseUrl.replaceAll('/api/v1', '')}/uploads/${med.imageUrl}',
                                  width: 50, height: 50, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.medication, color: Colors.white30),
                                )
                              : const Icon(Icons.medication, color: Colors.white30),
                          ),
                          title: Text(med.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          subtitle: Text(med.formattedPrice, style: const TextStyle(color: Color(0xFF4A90E2))),
                          onTap: () {
                            Navigator.pop(context);
                            onConfirm(); 
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasText = recognizedText.trim().isNotEmpty;
    final isLoading = scanState == ScanState.capturing || scanState == ScanState.processing;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 14),

          if (hasText) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.check_circle, color: HimsTheme.primaryBlue, size: 16),
                      const SizedBox(width: 8),
                      const Text('Распознан текст:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    recognizedText,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          if (scanState == ScanState.success)
            Row(
              children: [
                Expanded(child: _outlineBtn('Повторить', Icons.refresh, onReset)),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: _primaryBtn(
                    'Найти лекарство', 
                    Icons.search, 
                    () => _handleFindMedicine(context) // Вызываем исправленную функцию
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: isLoading
                  ? _loadingBtn(scanState == ScanState.capturing ? 'Снимаем...' : 'Распознаём...')
                  : _primaryBtn(_getButtonText(), _getButtonIcon(), onScan),
            ),
        ],
      ),
    );
  }

  // Вспомогательные методы кнопок (оставляем как были)
  String _getButtonText() {
    if (scannerMode == ScannerMode.camera) {
      return isCameraReady ? 'Сканировать' : 'Включить камеру';
    }
    return hasSelectedImage ? 'Распознать текст' : 'Выбрать изображение';
  }

  IconData _getButtonIcon() {
    if (scannerMode == ScannerMode.camera) {
      return isCameraReady ? Icons.camera_alt : Icons.camera_alt_outlined;
    }
    return hasSelectedImage ? Icons.text_snippet_outlined : Icons.photo_library_outlined;
  }

  Widget _primaryBtn(String label, IconData icon, VoidCallback onTap) => ElevatedButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 18),
    label: Text(label),
    style: ElevatedButton.styleFrom(
      backgroundColor: HimsTheme.primaryBlue,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  Widget _outlineBtn(String label, IconData icon, VoidCallback onTap) => OutlinedButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 18),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      side: const BorderSide(color: Colors.white30),
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
 
class _ScanHint extends StatelessWidget {
  final ScanState state;
  const _ScanHint({required this.state});
 
  @override
  Widget build(BuildContext context) {
    final (icon, text, color) = switch (state) {
      ScanState.success => (
        Icons.check_circle_outline,
        'Текст найден — нажми «Найти»',
        HimsTheme.primaryBlue,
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
        'Наведите камеру на упаковку',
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
 
class _RecognizeResult {
  final String recognizedText;
  final List<_TextBlock> textBlocks;
  _RecognizeResult({required this.recognizedText, required this.textBlocks});
 
  factory _RecognizeResult.fromJson(Map<String, dynamic> json) {
    if (json['medicine'] != null) {
      final medicine = json['medicine'] as Map<String, dynamic>;
      final name = medicine['name'] as String? ?? '';
      return _RecognizeResult(recognizedText: name, textBlocks: []);
    }
    final text = json['recognized_text'] as String? ?? '';
    final candidates = json['candidates'] as List<dynamic>? ?? [];
    if (candidates.isNotEmpty && text.isNotEmpty) {
      final first = candidates[0] as Map<String, dynamic>;
      final name = first['name'] as String? ?? text;
      return _RecognizeResult(recognizedText: name, textBlocks: []);
    }
    return _RecognizeResult(recognizedText: text, textBlocks: []);
  }
}
 
class _TextBlock {
  final Rect rect;
  _TextBlock({required this.rect});
}
 
// Интерактивное изображение для веба (bytes)
class _InteractiveImage extends StatefulWidget {
  final Uint8List imageBytes;
  final Function(Size)? onImageLoaded;
 
  const _InteractiveImage({required this.imageBytes, this.onImageLoaded});
 
  @override
  State<_InteractiveImage> createState() => _InteractiveImageState();
}
 
class _InteractiveImageState extends State<_InteractiveImage> {
  final TransformationController _transformationController =
      TransformationController();
 
  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transformationController,
      minScale: 0.5,
      maxScale: 4.0,
      child: Image.memory(widget.imageBytes, fit: BoxFit.contain),
    );
  }
}
 
// Интерактивное изображение для мобильных (file)
class _InteractiveImageFile extends StatefulWidget {
  final String imagePath;
  final Function(Size)? onImageLoaded;
 
  const _InteractiveImageFile({required this.imagePath, this.onImageLoaded});
 
  @override
  State<_InteractiveImageFile> createState() => _InteractiveImageFileState();
}
 
class _InteractiveImageFileState extends State<_InteractiveImageFile> {
  final TransformationController _transformationController =
      TransformationController();
 
  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transformationController,
      minScale: 0.5,
      maxScale: 4.0,
      child: Image.file(File(widget.imagePath), fit: BoxFit.contain),
    );
  }
}
 