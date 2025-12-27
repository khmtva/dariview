import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/medicine_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/hims_medicine_card.dart';
import 'add_medicine_page.dart';
import 'medicine_detail_page.dart';
import '../../core/theme/hims_theme.dart';

/// Главный экран приложения: список популярных лекарств
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchMode = false;
  String _sortBy = 'name'; // name, price, stock
  bool _showOnlyInStock = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _isSearchMode = !_isSearchMode;
      if (!_isSearchMode) {
        _searchController.clear();
        context.read<MedicineProvider>().searchResults.clear();
      }
    });
  }

  void _performSearch(String query) {
    if (query.trim().length >= 2) {
      context.read<MedicineProvider>().searchMedicines(query);
    }
  }

  List<MedicineUiModel> _getFilteredMedicines(List<MedicineUiModel> medicines) {
    var filtered = List<MedicineUiModel>.from(medicines);

    // Фильтр по наличию
    if (_showOnlyInStock) {
      filtered = filtered.where((m) => m.stock > 0).toList();
    }

    // Сортировка
    filtered.sort((a, b) {
      switch (_sortBy) {
        case 'price':
          final priceA = a.price ?? 0;
          final priceB = b.price ?? 0;
          return priceA.compareTo(priceB);
        case 'stock':
          return b.stock.compareTo(a.stock);
        case 'name':
        default:
          return a.name.compareTo(b.name);
      }
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<MedicineProvider>(
        builder: (context, provider, child) {
          // Определяем, какой список показывать
          final medicines = _isSearchMode
              ? provider.searchResults
              : provider.popularMedicines;

          final filteredMedicines = _getFilteredMedicines(medicines);

          return CustomScrollView(
            slivers: [
              // AppBar в стиле hims
              SliverAppBar(
                expandedHeight: _isSearchMode ? 80 : 100,
                floating: true,
                pinned: true,
                backgroundColor: HimsTheme.white,
                elevation: 0,
                flexibleSpace: FlexibleSpaceBar(
                  title: _isSearchMode
                      ? TextField(
                          controller: _searchController,
                          autofocus: true,
                          style: const TextStyle(color: HimsTheme.black),
                          decoration: const InputDecoration(
                            hintText: 'Поиск лекарств...',
                            hintStyle: TextStyle(color: HimsTheme.grayMedium),
                            border: InputBorder.none,
                            prefixIcon: Icon(Icons.search, color: HimsTheme.black),
                          ),
                          onChanged: _performSearch,
                        )
                      : const Text(
                          'Treats Subscription',
                          style: TextStyle(
                            color: HimsTheme.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                ),
                actions: [
                  // Профиль пользователя
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, child) {
                      if (authProvider.currentUser != null) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: HimsTheme.primaryBeige,
                            child: Text(
                              authProvider.currentUser!.username[0].toUpperCase(),
                              style: const TextStyle(
                                color: HimsTheme.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                  if (!_isSearchMode)
                    PopupMenuButton(
                      icon: const Icon(Icons.more_vert, color: HimsTheme.black),
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          child: const Row(
                            children: [
                              Icon(Icons.filter_list, size: 20),
                              SizedBox(width: 8),
                              Text('Фильтры'),
                            ],
                          ),
                          onTap: () {
                            Future.delayed(
                              const Duration(milliseconds: 100),
                              () {
                                showModalBottomSheet(
                                  context: context,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(20),
                                    ),
                                  ),
                                  builder: (context) => _FilterBottomSheet(
                                    sortBy: _sortBy,
                                    showOnlyInStock: _showOnlyInStock,
                                    onSortChanged: (value) {
                                      setState(() => _sortBy = value);
                                    },
                                    onStockFilterChanged: (value) {
                                      setState(() => _showOnlyInStock = value);
                                    },
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  IconButton(
                    icon: Icon(
                      _isSearchMode ? Icons.close : Icons.search,
                      color: HimsTheme.black,
                    ),
                    onPressed: _toggleSearch,
                  ),
                ],
              ),

              // Фильтры (если активны)
              if (_showOnlyInStock || _sortBy != 'name')
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        if (_showOnlyInStock)
                          Chip(
                            label: const Text('В наличии'),
                            onDeleted: () {
                              setState(() => _showOnlyInStock = false);
                            },
                            backgroundColor: HimsTheme.primaryBeige,
                          ),
                        if (_sortBy != 'name')
                          Chip(
                            label: Text(
                              _sortBy == 'price'
                                  ? 'По цене'
                                  : 'По наличию',
                            ),
                            onDeleted: () {
                              setState(() => _sortBy = 'name');
                            },
                            backgroundColor: HimsTheme.primaryBeige,
                          ),
                      ],
                    ),
                  ),
                ),

              // Контент
              if (provider.isLoading && filteredMedicines.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (provider.error != null && filteredMedicines.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              size: 64, color: HimsTheme.accentRed),
                          const SizedBox(height: 12),
                          Text(
                            provider.error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: HimsTheme.black),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _isSearchMode
                                ? () => _performSearch(_searchController.text)
                                : provider.loadPopularMedicines,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: HimsTheme.black,
                              foregroundColor: HimsTheme.white,
                            ),
                            child: const Text('Повторить'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (filteredMedicines.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isSearchMode ? Icons.search_off : Icons.medication,
                          size: 64,
                          color: HimsTheme.grayMedium,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _isSearchMode
                              ? 'Ничего не найдено'
                              : 'Нет данных о лекарствах',
                          style: const TextStyle(
                            fontSize: 18,
                            color: HimsTheme.grayDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.75,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final medicine = filteredMedicines[index];
                        return HimsMedicineCard(
                          medicine: medicine,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MedicineDetailPage(
                                  medicineId: medicine.id,
                                ),
                              ),
                            );
                          },
                        );
                      },
                      childCount: filteredMedicines.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          // Показываем кнопку добавления только для админов
          if (authProvider.isAdmin) {
            return FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const AddMedicinePage()),
                );
                if (result == true) {
                  context.read<MedicineProvider>().loadPopularMedicines();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Добавить'),
              backgroundColor: HimsTheme.black,
              foregroundColor: HimsTheme.white,
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

/// Bottom Sheet для фильтров
class _FilterBottomSheet extends StatelessWidget {
  final String sortBy;
  final bool showOnlyInStock;
  final ValueChanged<String> onSortChanged;
  final ValueChanged<bool> onStockFilterChanged;

  const _FilterBottomSheet({
    required this.sortBy,
    required this.showOnlyInStock,
    required this.onSortChanged,
    required this.onStockFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Фильтры и сортировка',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Сортировка',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          RadioListTile<String>(
            title: const Text('По названию'),
            value: 'name',
            groupValue: sortBy,
            onChanged: (value) {
              if (value != null) onSortChanged(value);
              Navigator.of(context).pop();
            },
          ),
          RadioListTile<String>(
            title: const Text('По цене'),
            value: 'price',
            groupValue: sortBy,
            onChanged: (value) {
              if (value != null) onSortChanged(value);
              Navigator.of(context).pop();
            },
          ),
          RadioListTile<String>(
            title: const Text('По наличию'),
            value: 'stock',
            groupValue: sortBy,
            onChanged: (value) {
              if (value != null) onSortChanged(value);
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Только в наличии'),
            value: showOnlyInStock,
            onChanged: (value) {
              onStockFilterChanged(value);
            },
          ),
        ],
      ),
    );
  }
}

