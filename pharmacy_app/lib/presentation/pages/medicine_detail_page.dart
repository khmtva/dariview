import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
 
import '../providers/medicine_provider.dart';
import '../models/medicine_ui_model.dart';
import '../providers/favorites_provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/hims_theme.dart';
 
/// Страница детальной информации о лекарстве с аналогами
class MedicineDetailPage extends StatefulWidget {
  final String medicineId;
 
  const MedicineDetailPage({
    super.key,
    required this.medicineId,
  });
 
  @override
  State<MedicineDetailPage> createState() => _MedicineDetailPageState();
}
 
class _MedicineDetailPageState extends State<MedicineDetailPage> {
  @override
  void initState() {
    super.initState();
    // Загружаем детальную информацию при открытии страницы
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<MedicineProvider>();
      provider.clearSelectedMedicine();
      provider.loadMedicineDetails(widget.medicineId);
    });
  }
 
 
 
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedicineProvider>();
    final medicine = provider.selectedMedicine;
    final favoritesProvider = context.watch<FavoritesProvider>();
 
 
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Информация о лекарстве'),
        actions: medicine != null
            ? [
                IconButton(
                  icon: Icon(
                    favoritesProvider.isFavorite(medicine!.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: favoritesProvider.isFavorite(medicine!.id)
                        ? Theme.of(context).colorScheme.error
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                  onPressed: () {
                    favoritesProvider.toggleFavorite(medicine!.id);
                  },
                ),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      child: Row(
                        children: [
                          Icon(Icons.share, size: 20),
                          SizedBox(width: 8),
                          Text('Поделиться'),
                        ],
                      ),
                    ),
                  ],
                ),
              ]
            : null,
      ),
      body: provider.isLoading && medicine == null
          ? const Center(child: CircularProgressIndicator())
          : medicine == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        provider.error ?? 'Лекарство не найдено',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          provider.loadMedicineDetails(widget.medicineId);
                        },
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                )
              : CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _MedicineHeaderSection(medicine: medicine!),
                    ),
                    SliverToBoxAdapter(
                      child: _MedicineContentSection(medicine: medicine!),
                    ),
                    SliverToBoxAdapter(
                      child: _MedicineAnalogsSection(
                        baseMedicine: medicine!,
                        provider: provider,
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 100),
                    ),
                  ],
                ),
 
    );
  }
}
 
class _MedicineHeaderSection extends StatefulWidget {
  final MedicineUiModel medicine;
  const _MedicineHeaderSection({required this.medicine});
  @override
  State<_MedicineHeaderSection> createState() => _MedicineHeaderSectionState();
}
 
class _MedicineHeaderSectionState extends State<_MedicineHeaderSection> {
  String? _fetchedImageUrl;
  bool _loadingImage = false;

  void _showAddReminderDialog(BuildContext context) {
    final nameController = TextEditingController(text: widget.medicine.name);
    final dosageController = TextEditingController(text: widget.medicine.dosage);
    TimeOfDay selectedTime = const TimeOfDay(hour: 9, minute: 0);
    DateTime startDate = DateTime.now();
    DateTime endDate = DateTime.now().add(const Duration(days: 7));

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.add_alert, color: HimsTheme.primaryBlue),
              SizedBox(width: 8),
              Text('Добавить напоминание'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Название',
                    prefixIcon: Icon(Icons.medication),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dosageController,
                  decoration: const InputDecoration(
                    labelText: 'Дозировка',
                    prefixIcon: Icon(Icons.straighten),
                  ),
                ),
                const SizedBox(height: 12),
                // Время приёма
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.access_time),
                  title: const Text('Время приёма'),
                  trailing: Text(
                    selectedTime.format(context),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (time != null) {
                      setDialogState(() => selectedTime = time);
                    }
                  },
                ),
                // Период
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.date_range),
                  title: const Text('Начало'),
                  trailing: Text(
                    '${startDate.day}.${startDate.month}.${startDate.year}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: startDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setDialogState(() => startDate = date);
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const SizedBox(width: 24),
                  title: const Text('Окончание'),
                  trailing: Text(
                    '${endDate.day}.${endDate.month}.${endDate.year}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: endDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setDialogState(() => endDate = date);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                // TODO: сохранить напоминание
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Напоминание добавлено'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.medicine.imageUrl == null || widget.medicine.imageUrl!.isEmpty) {
      _fetchImage();
    }
  }
 
  Future<void> _fetchImage() async {
    if (_loadingImage) return;
    setState(() => _loadingImage = true);
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/medicines/find-image');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'query': '${widget.medicine.name} препарат упаковка'}),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final url = data['image_url'] as String?;
        if (url != null && url.isNotEmpty && mounted) {
          setState(() => _fetchedImageUrl = url);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingImage = false);
  }
 
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rawImageUrl = (widget.medicine.imageUrl?.isNotEmpty == true)
        ? widget.medicine.imageUrl
        : _fetchedImageUrl;
    
    // Формируем полный URL с baseUrl если нужно
    final String? imageUrl = rawImageUrl != null && rawImageUrl.isNotEmpty
        ? (rawImageUrl.startsWith('http') ? rawImageUrl : '${AppConstants.imageBaseUrl}$rawImageUrl')
        : null;
 
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          height: 220,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(24),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: imageUrl != null && imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Center(
                      child: Icon(Icons.medication_liquid, size: 96,
                          color: theme.colorScheme.primary),
                    ),
                  )
                : _loadingImage
                    ? const Center(child: CircularProgressIndicator())
                    : Center(
                        child: Icon(Icons.medication_liquid, size: 96,
                            color: theme.colorScheme.primary),
                      ),
          ),
        ),
 
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.medicine.name,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              // Крупная цена
              if (widget.medicine.price != null)
                Row(
                  children: [
                    Text(
                      '${widget.medicine.price!.toStringAsFixed(0)} ₸',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: HimsTheme.primaryBlue,
                      ),
                    ),
                    if (widget.medicine.oldPrice != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${widget.medicine.oldPrice!.toStringAsFixed(0)} ₸',
                        style: theme.textTheme.titleMedium?.copyWith(
                          decoration: TextDecoration.lineThrough,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: 4),
              if (widget.medicine.manufacturer != null &&
                  widget.medicine.manufacturer!.isNotEmpty)
                Text(
                  widget.medicine.manufacturer!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: HimsTheme.grayMedium,
                  ),
                ),
              const SizedBox(height: 12),
 
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Чип категории/описания
                  if (widget.medicine.category.isNotEmpty)
                    Chip(
                      avatar: Icon(
                        Icons.label_outline,
                        size: 18,
                        color: HimsTheme.primaryBlue,
                      ),
                      label: Text(widget.medicine.category),
                      backgroundColor: HimsTheme.primaryBlue.withOpacity(0.08),
                      labelStyle: theme.textTheme.bodySmall?.copyWith(
                        color: HimsTheme.primaryBlue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  // Чип рецепта
                  if (widget.medicine.prescriptionRequired)
                    Chip(
                      avatar: Icon(
                        Icons.medical_services_outlined,
                        size: 18,
                        color: HimsTheme.accentRed,
                      ),
                      label: const Text('По рецепту'),
                      backgroundColor: HimsTheme.accentRed.withOpacity(0.08),
                      labelStyle: theme.textTheme.bodySmall?.copyWith(
                        color: HimsTheme.accentRed,
                        fontWeight: FontWeight.w500,
                      ),
                    )
                  else
                    Chip(
                      avatar: Icon(
                        Icons.shopping_bag_outlined,
                        size: 18,
                        color: Colors.green,
                      ),
                      label: const Text('Без рецепта'),
                      backgroundColor: Colors.green.withOpacity(0.08),
                      labelStyle: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  if (widget.medicine.dosage.isNotEmpty)
                    Chip(
                      label: Text(widget.medicine.dosage),
                      backgroundColor: theme.colorScheme.surface,
                      labelStyle: theme.textTheme.bodySmall,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              // Кнопка добавления напоминания
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showAddReminderDialog(context),
                  icon: const Icon(Icons.add_alert_outlined),
                  label: const Text('Добавить напоминание'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HimsTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }
}
 
 
 
class _MedicineContentSection extends StatelessWidget {
  final MedicineUiModel medicine;
 
  const _MedicineContentSection({
    required this.medicine,
  });
 
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
 
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (medicine.description != null &&
              medicine.description!.isNotEmpty)
            Card(
              child: ExpansionTile(
                title: const Text('Описание'),
                childrenPadding:
                    const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Text(
                    medicine.description!,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
 
          if (medicine.dosage != null && medicine.dosage!.isNotEmpty)
            Card(
              child: ExpansionTile(
                title: const Text('Инструкция / дозировка'),
                childrenPadding:
                    const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Text(
                    medicine.dosage!,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
 
          if (medicine.contraindications != null &&
              medicine.contraindications!.isNotEmpty)
            Card(
              color: Colors.red[50],
              child: ExpansionTile(
                leading: Icon(Icons.warning,
                    color: theme.colorScheme.error),
                title: const Text('Противопоказания'),
                childrenPadding:
                    const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Text(
                    medicine.contraindications!,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
 
          if (medicine.activeSubstances.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Активные вещества',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: medicine.activeSubstances
                  .map(
                    (substance) => Chip(
                      label: Text(substance),
                    ),
                  )
                  .toList(),
            ),
          ],
 
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
 
class _MedicineAnalogsSection extends StatelessWidget {
  final MedicineUiModel baseMedicine;
  final MedicineProvider provider;
 
  const _MedicineAnalogsSection({
    required this.baseMedicine,
    required this.provider,
  });
 
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
 
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Аналоги по МНН',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (provider.medicineAnalogs.where((a) => a.id != baseMedicine.id).isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: HimsTheme.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${provider.medicineAnalogs.where((a) => a.id != baseMedicine.id).length}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: HimsTheme.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Действующее вещество: ${baseMedicine.activeSubstances.isNotEmpty ? baseMedicine.activeSubstances.first : "Не указано"}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: HimsTheme.grayMedium,
            ),
          ),
          const SizedBox(height: 16),
          if (provider.isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (provider.medicineAnalogs.where((a) => a.id != baseMedicine.id).isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: HimsTheme.grayLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Аналоги не найдены',
                style: theme.textTheme.bodyMedium,
              ),
            )
          else
            Column(
              children: [
                // Баннер экономии
                if (_calculateMaxSavings(baseMedicine, provider.medicineAnalogs.where((a) => a.id != baseMedicine.id).toList()) > 0)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: HimsTheme.primaryBlue.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.savings_outlined,
                          color: HimsTheme.primaryBlue,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Экономия до ${_calculateMaxSavings(baseMedicine, provider.medicineAnalogs.where((a) => a.id != baseMedicine.id).toList()).toStringAsFixed(0)} ₸ на аналогах',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: HimsTheme.primaryBlue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                // Список аналогов
                ...provider.medicineAnalogs
                  .where((analog) => analog.id != baseMedicine.id)
                  .take(5)
                  .map((analog) {
                  final bool isCheaper = baseMedicine.price != null &&
                      analog.price != null &&
                      analog.price! < baseMedicine.price!;
                  final double? savings = isCheaper
                      ? baseMedicine.price! - analog.price!
                      : null;
 
                  return InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MedicineDetailPage(
                            medicineId: analog.id,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          // Изображение
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Builder(
                              builder: (context) {
                                // Формируем полный URL с baseUrl если нужно
                                final String? fullImageUrl = analog.imageUrl != null
                                    ? (analog.imageUrl!.startsWith('http') 
                                        ? analog.imageUrl 
                                        : '${AppConstants.apiBaseUrl}${analog.imageUrl}')
                                    : null;
                                
                                if (fullImageUrl == null) {
                                  return Icon(
                                    Icons.medication,
                                    color: HimsTheme.primaryBlue,
                                  );
                                }
                                
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    fullImageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Icon(
                                      Icons.medication,
                                      color: HimsTheme.primaryBlue,
                                    ),
                                  ),
                                );
                              }
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Информация
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  analog.name,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${analog.manufacturer}, ${analog.country}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: HimsTheme.grayMedium,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      size: 14,
                                      color: Colors.amber,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      analog.rating != null 
                                        ? analog.rating!.toStringAsFixed(1) 
                                        : '-',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // Цена и экономия
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (analog.price != null)
                                Text(
                                  '${analog.price!.toStringAsFixed(0)} ₸',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (savings != null && savings > 0)
                                Text(
                                  '-${savings.toStringAsFixed(0)} ₸',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: HimsTheme.primaryBlue,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ],
            ),
        ],
      ),
    );
  }
 
  double _calculateMaxSavings(MedicineUiModel base, List<MedicineUiModel> analogs) {
    if (base.price == null) return 0;
    double maxSavings = 0;
    for (final analog in analogs) {
      if (analog.price != null && analog.price! < base.price!) {
        final savings = base.price! - analog.price!;
        if (savings > maxSavings) maxSavings = savings;
      }
    }
    return maxSavings;
  }
}