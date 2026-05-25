import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
 
import '../providers/medicine_provider.dart';
import '../models/medicine_ui_model.dart';
import '../providers/favorites_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/hims_medicine_card.dart';
import 'add_medicine_page.dart';
import 'medicine_detail_page.dart';
import 'web_camera_page.dart';
import 'enhanced_medicine_scanner.dart';
import '../../core/theme/hims_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../data/models/medicine_category.dart';
import '../../data/models/medicine_detail.dart';
 
/// Главный экран в стиле PharmaVision
class HomePage extends StatefulWidget {
  const HomePage({super.key});
 
  @override
  State<HomePage> createState() => _HomePageState();
}
 
class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchMode = false;
  final String _baseUrl = "http://127.0.0.1:8008";
 
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MedicineProvider>().loadPopularMedicines();
    });
  }
 
  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }
 
  void _performSearch(String query) async {
    if (query.trim().length >= 2) {
      setState(() {
        _isSearchMode = true;
      });
      await context.read<MedicineProvider>().searchMedicines(query);
    } else {
      if (_isSearchMode) {
        setState(() {
          _isSearchMode = false;
        });
      }
    }
  }
 
  void _showCategoryMedicines(MedicineCategory category) {
    // Загружаем лекарства по категории из API
    context.read<MedicineProvider>().loadMedicinesByCategory(category.mongoCategory);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Consumer<MedicineProvider>(
        builder: (context, provider, child) {
          final medicines = provider.searchResults;
          final isLoading = provider.isLoading;
          
          return Container(
            height: MediaQuery.of(context).size.height * 0.8,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(category.icon, color: category.color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(category.name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                if (isLoading)
                  const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (medicines.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.medication_outlined, size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text(
                            'Нет лекарств в категории',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: medicines.length,
                      itemBuilder: (context, index) {
                        final medicine = medicines[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).pop();
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MedicineDetailPage(medicineId: medicine.id),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Фото лекарства
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: category.color.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: medicine.imageUrl != null && medicine.imageUrl!.isNotEmpty
                                      ? Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: Image.network(
                                              medicine.imageUrl!,
                                              fit: BoxFit.contain,
                                              errorBuilder: (_, __, ___) => Icon(Icons.medication, color: category.color),
                                            ),
                                          ),
                                        )
                                      : Icon(Icons.medication, color: category.color),
                                  ),
                                  const SizedBox(width: 16),
                                  // Информация о лекарстве
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          medicine.name,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        if (medicine.manufacturer != null)
                                          Text(
                                            medicine.manufacturer!,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${medicine.price?.toStringAsFixed(0) ?? '0'} ₸',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: category.color,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
 
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedicineProvider>();
 
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          // 1. Красочный градиентный хедер
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    HimsTheme.primaryBlue.withOpacity(0.15),
                    HimsTheme.secondaryBlue.withOpacity(0.1),
                    Theme.of(context).colorScheme.surface,
                  ],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Приветствие
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Добро пожаловать',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Text(
                                    'Dari',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: HimsTheme.primaryBlue,
                                    ),
                                  ),
                                  Text(
                                    'VIEW',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w300,
                                      color: HimsTheme.secondaryBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          // Колокольчик уведомлений
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Уведомления пока не реализованы'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: HimsTheme.primaryBlue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.notifications_outlined,
                                  color: HimsTheme.primaryBlue,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Поисковое поле с кнопкой сканера
                      Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Найти лекарство, МНН или симптом...',
                                  hintStyle: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.search,
                                    color: HimsTheme.primaryBlue,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 16,
                                  ),
                                ),
                                onChanged: _performSearch,
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.only(right: 8),
                              child: ValueListenableBuilder(
                                valueListenable: _searchController,
                                builder: (context, value, child) {
                                  if (value.text.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  return IconButton(
                                    icon: Icon(
                                      Icons.clear,
                                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _isSearchMode = false;
                                      });
                                      context.read<MedicineProvider>().clearSearchResults();
                                    },
                                  );
                                },
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: HimsTheme.primaryBlue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.document_scanner_outlined,
                                  color: HimsTheme.primaryBlue,
                                ),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => MedicineScannerScreen(
                                        onTextRecognized: (text) {
                                          context.read<MedicineProvider>().searchMedicines(text);
                                        },
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
 
          // 2. Основной контент
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  
                  // Результаты поиска
                  if (_isSearchMode) ...[
                    if (provider.isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(40),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (provider.searchResults.isEmpty)
                      _buildEmptySearchState()
                    else
                      _buildSearchResults(provider),
                  ] else ...[
                    // Главная страница
                    _buildCategoriesSection(),
                    const SizedBox(height: 32),
                    _buildOffersSection(),
                    const SizedBox(height: 32),
                    _buildScanBanner(),
                    const SizedBox(height: 40),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
 
  // --- Вспомогательные методы для красочного UI ---
 
  Widget _buildEmptySearchState() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(
            Icons.search_off,
            size: 80,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          const Text(
            'Ничего не найдено',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: HimsTheme.grayDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Попробуйте другой запрос или отсканируйте упаковку',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: HimsTheme.grayMedium,
            ),
          ),
        ],
      ),
    );
  }
 
  Widget _buildSearchResults(MedicineProvider provider) {
    // Показываем индикатор загрузки из provider
    if (provider.isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(),
        ),
      );
    }
 
    // Разделяем результаты: первое - основное лекарство, остальные - аналоги
    final mainMedicine = provider.searchResults.isNotEmpty ? provider.searchResults.first : null;
    final analogs = provider.searchResults.length > 1 
        ? provider.searchResults.sublist(1) 
        : <MedicineUiModel>[];
 
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Счетчик результатов
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Найдено: ${provider.searchResults.length} (${analogs.isNotEmpty ? '1 лекарство + ${analogs.length} аналогов' : '1 лекарство'})',
            style: const TextStyle(
              color: Colors.green,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 16),
        
        // Основное найденное лекарство
        if (mainMedicine != null) ...[
          Text(
            'Лекарство',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          _buildMedicineCard(mainMedicine, isMain: true),
        ],
        
        // Аналоги
        if (analogs.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              const Icon(
                Icons.sync_alt,
                color: Colors.orange,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Аналоги с тем же действием',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: HimsTheme.black,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${analogs.length}',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Лекарства с похожим составом и эффектом',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 12),
          ...analogs.map((medicine) => _buildMedicineCard(medicine, isAnalog: true)),
        ],
        
        // Если аналогов нет
        if (analogs.isEmpty && mainMedicine != null) ...[
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.orange.withOpacity(0.3),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.orange,
                  size: 20,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Аналоги не найдены. Попробуйте поискать по активному веществу.',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
 
  Widget _buildMedicineCard(dynamic medicine, {bool isMain = false, bool isAnalog = false}) {
    // Получаем причину аналогичности из модели (если есть)
    final analogReason = medicine is MedicineUiModel 
        ? (medicine as dynamic).analogReason 
        : null;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: isMain 
            ? Border.all(color: HimsTheme.primaryBlue.withOpacity(0.3), width: 2)
            : isAnalog
                ? Border.all(color: Colors.orange.withOpacity(0.2), width: 1)
                : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMain || isAnalog)
            Container(
              margin: const EdgeInsets.only(left: 16, top: 12, right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isMain 
                    ? HimsTheme.primaryBlue.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isMain ? Icons.star : Icons.sync_alt,
                    size: 14,
                    color: isMain ? HimsTheme.primaryBlue : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isMain 
                          ? 'Основное лекарство' 
                          : (analogReason ?? 'Аналог'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isMain ? HimsTheme.primaryBlue : Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Builder(
              builder: (context) {
                final imageUrl = medicine.imageUrl != null && medicine.imageUrl!.isNotEmpty
                    ? (medicine.imageUrl!.startsWith('http') 
                        ? medicine.imageUrl! 
                        : '$_baseUrl${medicine.imageUrl}')
                    : '';
                print('DEBUG: Loading image: $imageUrl');
                
                if (imageUrl.isEmpty) {
                  return Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isMain 
                          ? HimsTheme.primaryBlue.withOpacity(0.1)
                          : isAnalog
                              ? Colors.orange.withOpacity(0.1)
                              : HimsTheme.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.medication,
                      color: isMain 
                          ? HimsTheme.primaryBlue
                          : isAnalog
                              ? Colors.orange
                              : HimsTheme.primaryBlue,
                    ),
                  );
                }
                
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    imageUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, _) {
                      print('DEBUG: Image error for $imageUrl: $err');
                      return Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isMain 
                              ? HimsTheme.primaryBlue.withOpacity(0.1)
                              : isAnalog
                                  ? Colors.orange.withOpacity(0.1)
                                  : HimsTheme.primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.medication,
                          color: isMain 
                              ? HimsTheme.primaryBlue
                              : isAnalog
                                  ? Colors.orange
                                  : HimsTheme.primaryBlue,
                        ),
                      );
                    },
                  ),
                );
              }
            ),
            title: Text(
              medicine.name ?? 'Без названия',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine.manufacturer ?? 'Производитель не указан',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                    fontSize: 13,
                  ),
                ),
                if (isAnalog && analogReason != null)
                  Text(
                    analogReason,
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isMain 
                    ? HimsTheme.primaryBlue.withOpacity(0.1)
                    : isAnalog
                        ? Colors.orange.withOpacity(0.1)
                        : HimsTheme.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${medicine.price?.toStringAsFixed(0) ?? '0'} ₸',
                style: TextStyle(
                  color: isMain 
                      ? HimsTheme.primaryBlue
                      : isAnalog
                          ? Colors.orange
                          : HimsTheme.primaryBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MedicineDetailPage(medicineId: medicine.id),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
 
  Widget _buildCategoriesSection() {
    // Categories with empty medicine lists - data will be loaded from backend
    final categories = [
      MedicineCategory(
        id: 'flu',
        name: 'Простуда',
        icon: Icons.coronavirus,
        color: const Color(0xFF4A90E2),
        productCount: 0,
        medicines: [],
      ),
      MedicineCategory(
        id: 'general',
        name: 'Общая',
        icon: Icons.healing,
        color: const Color(0xFFE74C3C),
        productCount: 0,
        medicines: [],
      ),
      MedicineCategory(
        id: 'heart',
        name: 'Сердце',
        icon: Icons.monitor_heart,
        color: const Color(0xFFFF6B6B),
        productCount: 0,
        medicines: [],
      ),
      MedicineCategory(
        id: 'vitamins',
        name: 'Витамины',
        icon: Icons.medication,
        color: const Color(0xFFF39C12),
        productCount: 0,
        medicines: [],
      ),
      MedicineCategory(
        id: 'digestion',
        name: 'Пищеварение',
        icon: Icons.science,
        color: const Color(0xFF27AE60),
        productCount: 0,
        medicines: [],
      ),
      MedicineCategory(
        id: 'allergy',
        name: 'Аллергия',
        icon: Icons.masks,
        color: const Color(0xFF9B59B6),
        productCount: 0,
        medicines: [],
      ),
      MedicineCategory(
        id: 'fever',
        name: 'Температура',
        icon: Icons.thermostat,
        color: const Color(0xFFE74C3C),
        productCount: 0,
        medicines: [],
      ),
      MedicineCategory(
        id: 'pain',
        name: 'Обезболивающие',
        icon: Icons.healing,
        color: const Color(0xFF4A90E2),
        productCount: 0,
        medicines: [],
      ),
    ];
 
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Категории',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 125,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              return Container(
                width: 110,
                margin: const EdgeInsets.only(right: 12),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _showCategoryMedicines(category),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: category.color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: category.color.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: category.color.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              category.icon,
                              color: category.color,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            category.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: category.color.withOpacity(0.9),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
 
  Widget _buildOffersSection() {
    final provider = context.watch<MedicineProvider>();
    final medicines = provider.popularMedicines.take(3).toList();
    
    // Colors for offer cards
    final colors = [
      const Color(0xFFE74C3C),
      const Color(0xFF3498DB),
      const Color(0xFF27AE60),
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Выгодные предложения',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Text(
              'Лучшее соотношение цены и качества',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 320,
          child: medicines.isEmpty
              ? _buildPlaceholderOffers(colors)
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: medicines.length,
                  itemBuilder: (context, index) {
                    final medicine = medicines[index];
                    final color = colors[index % colors.length];
                    final discount = medicine.discountPercent ?? 0;
                    final oldPrice = medicine.oldPrice?.toInt() ?? ((medicine.price ?? 0) * 1.3).toInt();

                    return _OfferCard(
                      medicine: medicine,
                      color: color,
                      discount: discount,
                      oldPrice: oldPrice,
                    );
                  },
                ),
        ),
      ],
    );
  }
  
  Widget _buildPlaceholderOffers(List<Color> colors) {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          width: 170,
          margin: const EdgeInsets.only(right: 16),
          decoration: BoxDecoration(
            color: colors[index].withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }
 
  Widget _buildScanBanner() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF27AE60),
            Color(0xFF2ECC71),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF27AE60).withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MedicineScannerScreen(
                  onTextRecognized: (text) {
                    context.read<MedicineProvider>().searchMedicines(text);
                  },
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.document_scanner_outlined,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Сканировать лекарство',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Наведите камеру на упаковку',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
 
String _getImageName(String medicineName) {
  // Convert to lowercase and replace spaces with underscores
  return medicineName.toLowerCase().replaceAll(' ', '_');
}

String _getActiveIngredient(String medicineName) {
  // Return empty string - data comes from backend
  return '';
}

String _getManufacturer(String medicineName) {
  // Return empty string - data comes from backend
  return '';
}
 
// Карточка предложения с динамическими данными
class _OfferCard extends StatelessWidget {
  final dynamic medicine;
  final Color color;
  final int discount;
  final int oldPrice;

  const _OfferCard({
    required this.medicine,
    required this.color,
    required this.discount,
    required this.oldPrice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.15),
            color.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            final medicineDetail = MedicineDetail(
              id: medicine.id ?? '',
              name: medicine.name ?? '',
              activeIngredient: medicine.activeIngredient ?? '',
              form: medicine.form ?? 'Таблетки',
              dosage: medicine.dosage ?? '',
              manufacturer: medicine.manufacturer ?? '',
              country: medicine.country ?? '',
              description: medicine.description ?? '',
              rating: medicine.rating ?? 0.0,
              reviewCount: medicine.reviewCount ?? 0,
              isPrescription: medicine.isPrescription ?? false,
              inStock: medicine.inStock ?? true,
              imageUrl: medicine.imageUrl ?? '',
              price: medicine.price ?? 0.0,
              oldPrice: oldPrice.toDouble(),
            );
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => _OfferDetailPage(medicine: medicineDetail),
              ),
            );
          },
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Фото лекарства
              Expanded(
                flex: 3,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          color.withOpacity(0.2),
                          color.withOpacity(0.05),
                        ],
                      ),
                    ),
                    child: medicine.imageUrl != null && medicine.imageUrl!.isNotEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(12),
                            child: Image.network(
                              medicine.imageUrl!,
                              fit: BoxFit.contain,
                            ),
                          )
                        : Icon(
                            Icons.medication,
                            size: 48,
                            color: color.withOpacity(0.4),
                          ),
                  ),
                ),
              ),
              // Информация о лекарстве
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Категория
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          medicine.category ?? 'Общее',
                          style: TextStyle(
                            color: color,
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Название
                      Text(
                        medicine.name ?? 'Без названия',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurface,
                          height: 1.1,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      // Активное вещество
                      if (medicine.activeSubstances != null && medicine.activeSubstances!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.secondaryContainer.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            medicine.activeSubstances!.first,
                            style: TextStyle(
                              fontSize: 7,
                              color: Theme.of(context).colorScheme.onSecondaryContainer,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const SizedBox(height: 3),
                      // Форма выпуска и дозировка в одной строке
                      if (medicine.form != null && medicine.form!.isNotEmpty || medicine.dosage != null && medicine.dosage!.isNotEmpty)
                        Row(
                          children: [
                            if (medicine.form != null && medicine.form!.isNotEmpty) ...[
                              Icon(
                                Icons.category,
                                size: 8,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  medicine.form!,
                                  style: TextStyle(
                                    fontSize: 7,
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            if (medicine.dosage != null && medicine.dosage!.isNotEmpty) ...[
                              Icon(
                                Icons.science,
                                size: 8,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  medicine.dosage!,
                                  style: TextStyle(
                                    fontSize: 7,
                                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      const SizedBox(height: 2),
                      // Производитель
                      Row(
                        children: [
                          Icon(
                            Icons.business,
                            size: 8,
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              medicine.manufacturer ?? '',
                              style: TextStyle(
                                fontSize: 7,
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Кнопка "Подробнее"
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            final medicineDetail = MedicineDetail(
                              id: medicine.id,
                              name: medicine.name ?? 'Без названия',
                              activeIngredient: medicine.activeIngredient ?? '',
                              form: medicine.form ?? 'Таблетки',
                              dosage: medicine.dosage ?? '',
                              manufacturer: medicine.manufacturer ?? '',
                              country: medicine.country ?? '',
                              description: medicine.description ?? '',
                              rating: medicine.rating ?? 0.0,
                              reviewCount: medicine.reviewCount ?? 0,
                              isPrescription: medicine.isPrescription ?? false,
                              inStock: medicine.inStock ?? true,
                              imageUrl: medicine.imageUrl ?? '',
                              price: medicine.price ?? 0.0,
                              oldPrice: oldPrice.toDouble(),
                            );
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _OfferDetailPage(medicine: medicineDetail),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: color,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'Подробнее',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Карточка предложения с динамической загрузкой фото
class _OfferCardWithImage extends StatefulWidget {
  final Map<String, dynamic> offer;
  final VoidCallback onTap;

  const _OfferCardWithImage({
    required this.offer,
    required this.onTap,
  });

  @override
  State<_OfferCardWithImage> createState() => _OfferCardWithImageState();
}

class _OfferCardWithImageState extends State<_OfferCardWithImage> {
  String? _fetchedImageUrl;
  bool _loadingImage = false;

  @override
  void initState() {
    super.initState();
    _fetchImage();
  }

  Future<void> _fetchImage() async {
    if (_loadingImage) return;
    setState(() => _loadingImage = true);
    
    // Сначала пробуем загрузить с сервера
    final localUrl = '${AppConstants.apiBaseUrl}/uploads/${_getImageName(widget.offer['name'] as String)}.jpg';
    
    try {
      final response = await http.head(Uri.parse(localUrl));
      if (response.statusCode == 200 && mounted) {
        setState(() => _fetchedImageUrl = localUrl);
        setState(() => _loadingImage = false);
        return;
      }
    } catch (_) {}
    
    // Если нет на сервере — ищем в интернете
    try {
      final uri = Uri.parse('${AppConstants.apiBaseUrl}/medicines/find-image');
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'query': '${widget.offer['name']} препарат упаковка'}),
      ).timeout(const Duration(seconds: 5));
      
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
    final offer = widget.offer;
    final color = offer['color'] as Color;
    
    return Container(
      width: 170,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.15),
            Theme.of(context).colorScheme.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Бейдж скидки
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '-${offer['discount']}%',
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                // Фото лекарства
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _fetchedImageUrl != null
                        ? Image.network(
                            _fetchedImageUrl!,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _buildFallbackImage(color),
                          )
                        : _loadingImage
                            ? Container(
                                width: 72,
                                height: 72,
                                child: const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : _buildFallbackImage(color),
                  ),
                ),
                const Spacer(),
                // Название
                Text(
                  offer['name'] as String,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                // Цены
                Row(
                  children: [
                    Text(
                      '${offer['newPrice']} ₸',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${offer['oldPrice']}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                        fontWeight: FontWeight.w400,
                        fontSize: 12,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackImage(Color color) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.medication, color: color, size: 32),
    );
  }
}

// Экран деталей предложения
class _OfferDetailPage extends StatelessWidget {
  final MedicineDetail medicine;
 
  const _OfferDetailPage({required this.medicine});
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(medicine.name ?? 'Лекарство')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Builder(
              builder: (context) {
                final rawImageUrl = medicine.imageUrl ?? '';
                final imageUrl = rawImageUrl.isNotEmpty
                    ? (rawImageUrl.startsWith('http') 
                        ? rawImageUrl 
                        : '${AppConstants.apiBaseUrl}$rawImageUrl')
                    : '';
                
                if (imageUrl.isEmpty) {
                  return Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Icon(Icons.medication, size: 64, color: Colors.grey),
                    ),
                  );
                }
                
                return Image.network(
                  imageUrl,
                  height: 150,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Icon(Icons.medication, size: 64, color: Colors.grey),
                    ),
                  ),
                );
              }
            ),
            const SizedBox(height: 16),
            Text(
              medicine.name ?? '',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(medicine.description ?? ''),
            const SizedBox(height: 16),
            Text('Активное вещество: ${medicine.activeIngredient}'),
            Text('Производитель: ${medicine.manufacturer}'),
            if (medicine.form != null && medicine.form!.isNotEmpty)
              Text('Форма: ${medicine.form}, дозировка: ${medicine.dosage}')
            else
              Text('Дозировка: ${medicine.dosage}'),
            const SizedBox(height: 16),
            Text('Цена: ${medicine.price} ₸',
                style: const TextStyle(color: Colors.green, fontSize: 18)),
            if (medicine.oldPrice != null)
              Text('Старая цена: ${medicine.oldPrice} ₸',
                  style: const TextStyle(
                      color: Colors.red,
                      decoration: TextDecoration.lineThrough)),
          ],
        ),
      ),
    );
  }
}