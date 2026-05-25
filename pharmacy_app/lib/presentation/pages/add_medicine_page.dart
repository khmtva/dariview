import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/medicine_provider.dart';
import '../models/medicine_ui_model.dart';
import '../../core/theme/hims_theme.dart';

class AddMedicinePage extends StatefulWidget {
  final MedicineUiModel? medicine;

  const AddMedicinePage({super.key, this.medicine});

  @override
  State<AddMedicinePage> createState() => _AddMedicinePageState();
}

class _AddMedicinePageState extends State<AddMedicinePage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _manufacturerController = TextEditingController();
  final _priceController = TextEditingController();
  final _limitRetailPriceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dosageController = TextEditingController();

  final _contraindicationsController = TextEditingController();
  final _imageUrlController = TextEditingController();



  String _imageFit = 'contain'; 
  bool _prescriptionRequired = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.medicine != null) {
      final m = widget.medicine!;
      _nameController.text = m.name;
      _manufacturerController.text = m.manufacturer;
      _priceController.text = (m.price ?? 0).toStringAsFixed(0);
      _limitRetailPriceController.text = (m.limitRetailPrice ?? 0).toStringAsFixed(0);
      _descriptionController.text = m.description ?? '';
      _dosageController.text = m.dosage ?? '';
      _contraindicationsController.text = m.contraindications ?? '';
      _imageUrlController.text = m.imageUrl ?? '';

      _imageFit = (m.imageFit == 'contain' || m.imageFit == 'cover') ? m.imageFit : 'contain';
      _prescriptionRequired = m.prescriptionRequired;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _manufacturerController.dispose();
    _priceController.dispose();
    _limitRetailPriceController.dispose();
    _descriptionController.dispose();
    _dosageController.dispose();
    _contraindicationsController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedicineProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.medicine != null ? 'Редактировать' : 'Добавить лекарство'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Название',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введите название';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _manufacturerController,
                  decoration: const InputDecoration(
                    labelText: 'Производитель',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введите производителя';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(
                    labelText: 'Цена',
                    suffixText: '₸',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введите цену';
                    }
                    final parsed = double.tryParse(value.replaceAll(',', '.'));
                    if (parsed == null || parsed <= 0) {
                      return 'Некорректная цена';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _limitRetailPriceController,
                  decoration: const InputDecoration(
                    labelText: 'Предельная цена (опционально)',
                    suffixText: '₸',
                    helperText: 'Максимальная цена из реестра РК',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value != null && value.trim().isNotEmpty) {
                      final parsed = double.tryParse(value.replaceAll(',', '.'));
                      if (parsed == null || parsed < 0) {
                        return 'Некорректная предельная цена';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Описание',
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                
                // --- Image Section ---
                TextFormField(
                  controller: _imageUrlController,
                  decoration: const InputDecoration(
                    labelText: 'URL изображения',
                    hintText: 'https://...',
                  ),
                  onChanged: (_) => setState(() {}), // Update preview
                ),
                const SizedBox(height: 12),
                
                // Image Fit Selection
                DropdownButtonFormField<String>(
                  value: _imageFit,
                  decoration: const InputDecoration(
                    labelText: 'Отображение фото',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'contain', child: Text('Вместить (без обрезки)')),
                    DropdownMenuItem(value: 'cover', child: Text('Заполнить (с обрезкой)')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _imageFit = value);
                    }
                  },
                ),
                
                const SizedBox(height: 8),
                if (_imageUrlController.text.isNotEmpty)
                  Container(
                    height: 150,
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          _imageUrlController.text,
                          fit: _imageFit == 'cover' ? BoxFit.cover : BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.broken_image, color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(provider),
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Загрузить'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _findImage(provider),
                        icon: const Icon(Icons.search),
                        label: const Text('Найти фото'),
                      ),
                    ),
                  ],
                ),
                // --- End Image Section ---

                const SizedBox(height: 12),
                TextFormField(
                  controller: _dosageController,
                  decoration: const InputDecoration(
                    labelText: 'Дозировка',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contraindicationsController,
                  decoration: const InputDecoration(
                    labelText: 'Противопоказания',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Требуется рецепт'),
                  value: _prescriptionRequired,
                  onChanged: (value) {
                    setState(() {
                      _prescriptionRequired = value;
                    });
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : () => _submit(provider),
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: const Text('Сохранить'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(MedicineProvider provider) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    final price = double.parse(_priceController.text.replaceAll(',', '.'));
    final limitRetailPriceText = _limitRetailPriceController.text.trim();
    final limitRetailPrice = limitRetailPriceText.isNotEmpty
        ? double.parse(limitRetailPriceText.replaceAll(',', '.'))
        : null;

    bool success;

    if (widget.medicine != null) {
      // Update
      success = await provider.updateMedicine(
        widget.medicine!.id,
        name: _nameController.text.trim(),
        manufacturer: _manufacturerController.text.trim(),
        price: price,
        limitRetailPrice: limitRetailPrice,
        imageUrl: _imageUrlController.text.trim().isEmpty
            ? null
            : _imageUrlController.text.trim(),
        imageFit: _imageFit,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        dosage: _dosageController.text.trim().isEmpty
            ? null
            : _dosageController.text.trim(),
        contraindications: _contraindicationsController.text.trim().isEmpty
            ? null
            : _contraindicationsController.text.trim(),
        prescriptionRequired: _prescriptionRequired,
      );
    } else {
      // Create
      success = await provider.createMedicine(
        name: _nameController.text.trim(),
        manufacturer: _manufacturerController.text.trim(),
        price: price,
        limitRetailPrice: limitRetailPrice,
        imageUrl: _imageUrlController.text.trim().isEmpty
            ? null
            : _imageUrlController.text.trim(),
        imageFit: _imageFit,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        dosage: _dosageController.text.trim().isEmpty
            ? null
            : _dosageController.text.trim(),
        contraindications: _contraindicationsController.text.trim().isEmpty
            ? null
            : _contraindicationsController.text.trim(),
        prescriptionRequired: _prescriptionRequired,
      );
    }

    setState(() {
      _isSubmitting = false;
    });

    if (success && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _pickImage(MedicineProvider provider) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );

      if (image != null) {
        // Upload
        ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('Загрузка изображения...')),
        );
        
        String? url;
        if (kIsWeb) {
             final bytes = await image.readAsBytes();
             url = await provider.uploadMedicineImage(image.path, bytes: bytes.toList(), fileName: image.name);
        } else {
             url = await provider.uploadMedicineImage(image.path);
        }

        if (url != null && mounted) {
          setState(() {
            _imageUrlController.text = url!;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка выбора фото: $e')),
        );
      }
    }
  }

  Future<void> _findImage(MedicineProvider provider) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала введите название лекарства')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Поиск фото для "$name"...')),
    );
    
    // Also include manufacturer for better results if available
    final manufacturer = _manufacturerController.text.trim();
    final query = manufacturer.isNotEmpty ? '$name $manufacturer упаковка' : '$name упаковка';

    final url = await provider.findMedicineImage(query); // using 'упаковка' (package) to get box image

    if (mounted) {
      if (url != null) {
        setState(() {
          _imageUrlController.text = url;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Фото не найдено')),
        );
      }
    }
  }
}
