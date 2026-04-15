import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/medicine_provider.dart';
import '../../core/theme/hims_theme.dart';
import 'add_medicine_page.dart';

/// Админ-панель для управления лекарствами
class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final medicineProvider = context.watch<MedicineProvider>();

    if (!authProvider.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Доступ запрещен')),
        body: const Center(
          child: Text('У вас нет прав доступа к этой странице'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Админ-панель')),
      body: RefreshIndicator(
        onRefresh: () => medicineProvider.loadPopularMedicines(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Статистика
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Статистика',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            title: 'Всего лекарств',
                            value:
                                '${medicineProvider.popularMedicines.length}',
                            icon: Icons.medication,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            title: 'В наличии',
                            value:
                                '${medicineProvider.popularMedicines.where((m) => m.stock > 0).length}',
                            icon: Icons.check_circle,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Действия
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Действия',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      leading: const Icon(Icons.add_circle_outline),
                      title: const Text('Добавить лекарство'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        final result = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => const AddMedicinePage(),
                          ),
                        );
                        if (result == true) {
                          medicineProvider.loadPopularMedicines();
                        }
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.refresh),
                      title: const Text('Обновить список'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        medicineProvider.loadPopularMedicines();
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Список лекарств для управления
            const Text(
              'Управление лекарствами',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...medicineProvider.popularMedicines.map(
              (medicine) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(medicine.name),
                  subtitle: Text(
                    '${medicine.manufacturer} • ${medicine.stock} шт.',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (medicine.price != null)
                        Text(
                          '${medicine.price!.toStringAsFixed(0)} ₸',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        color: Colors.blue,
                        onPressed: () async {
                          final result = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  AddMedicinePage(medicine: medicine),
                            ),
                          );
                          if (result == true) {
                            medicineProvider.loadPopularMedicines();
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: HimsTheme.accentRed,
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              title: const Text('Удалить лекарство'),
                              content: Text('Удалить "${medicine.name}"?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                  child: const Text('Отмена'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                  style: TextButton.styleFrom(
                                    foregroundColor: HimsTheme.accentRed,
                                  ),
                                  child: const Text('Удалить'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await medicineProvider.deleteMedicine(medicine.id);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HimsTheme.primaryBeige,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: HimsTheme.black),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: HimsTheme.grayDark),
          ),
        ],
      ),
    );
  }
}
