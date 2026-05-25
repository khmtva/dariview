import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/hims_theme.dart';
import '../../data/models/medicine_reminder.dart';
import '../widgets/medicine_reminder_card.dart';

class FamilyCabinetScreen extends StatefulWidget {
  const FamilyCabinetScreen({super.key});

  @override
  State<FamilyCabinetScreen> createState() => _FamilyCabinetScreenState();
}

class _FamilyCabinetScreenState extends State<FamilyCabinetScreen>
    with SingleTickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Семейная аптечка',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Управляйте напоминаниями о приеме лекарств',
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Content - только напоминания
            const Expanded(child: _RemindersTab()),
          ],
        ),
      ),
    );
  }
}

class _RemindersTab extends StatefulWidget {
  const _RemindersTab();

  @override
  State<_RemindersTab> createState() => _RemindersTabState();
}

class _RemindersTabState extends State<_RemindersTab> {
  // Mock data - в реальном приложении будет из состояния/базы данных
  late List<MedicineReminder> reminders;

  @override
  void initState() {
    super.initState();
    reminders = [];
  }

  void _toggleReminder(String id, bool isActive) {
    setState(() {
      final index = reminders.indexWhere((r) => r.id == id);
      if (index != -1) {
        reminders[index] = reminders[index].copyWith(isActive: isActive);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isActive ? 'Напоминание включено' : 'Напоминание выключено',
        ),
        backgroundColor: HimsTheme.primaryBlue,
      ),
    );
  }

  void _markDoseTaken(String id) {
    setState(() {
      final index = reminders.indexWhere((r) => r.id == id);
      if (index != -1) {
        final reminder = reminders[index];
        if (reminder.completedDoses < reminder.times.length) {
          reminders[index] = reminder.copyWith(
            completedDoses: reminder.completedDoses + 1,
          );
        }
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Доза отмечена как принятая!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showMedicineSelectionDialog(BuildContext context) {
    // Mock список лекарств - в реальном приложении будет из API
    final medicines = [
      'Ибупрофен',
      'Парацетамол',
      'Аспирин',
      'Амоксициллин',
      'Витамин C',
      'Витамин D',
      'Цитрамон',
      'Нурофен',
      'Панадол',
    ];

    final customMedicineController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выберите лекарство'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // TextField для самозаполнения
                TextField(
                  controller: customMedicineController,
                  decoration: InputDecoration(
                    labelText: 'Или введите название лекарства',
                    prefixIcon: const Icon(Icons.edit, color: HimsTheme.primaryBlue),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: HimsTheme.primaryBlue),
                    ),
                  ),
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) {
                      Navigator.pop(context);
                      _showAddReminderDialog(context, value.trim());
                    }
                  },
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Популярные лекарства:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 8),
                // Список популярных лекарств
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: medicines.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      leading: const Icon(Icons.medication, color: HimsTheme.primaryBlue),
                      title: Text(medicines[index]),
                      onTap: () {
                        Navigator.pop(context);
                        _showAddReminderDialog(context, medicines[index]);
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              if (customMedicineController.text.trim().isNotEmpty) {
                Navigator.pop(context);
                _showAddReminderDialog(context, customMedicineController.text.trim());
              }
            },
            child: const Text('Продолжить'),
          ),
        ],
      ),
    );
  }

  void _showAddReminderDialog(BuildContext context, String medicineName) {
    final dosageController = TextEditingController();
    final familyMemberController = TextEditingController();
    List<String> times = [];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Добавить напоминание: $medicineName'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: dosageController,
                  decoration: const InputDecoration(
                    labelText: 'Дозировка',
                    prefixIcon: Icon(Icons.medication),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: familyMemberController,
                  decoration: const InputDecoration(
                    labelText: 'Член семьи',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Время приёма:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: times.map((time) {
                    return Chip(
                      label: Text(time),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        setDialogState(() {
                          times.remove(time);
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (time != null) {
                      setDialogState(() {
                        times.add(
                          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                        );
                      });
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Добавить время'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                if (times.isNotEmpty && dosageController.text.isNotEmpty) {
                  setState(() {
                    reminders.add(
                      MedicineReminder(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        medicineName: medicineName,
                        dosage: dosageController.text,
                        times: times,
                        startDate: DateTime.now().toString().split(' ')[0],
                        endDate: DateTime.now().add(const Duration(days: 30)).toString().split(' ')[0],
                        isActive: true,
                        familyMember: familyMemberController.text.isNotEmpty
                            ? familyMemberController.text
                            : 'Я',
                        completedDoses: 0,
                      ),
                    );
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Напоминание добавлено'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.check),
              label: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(MedicineReminder reminder) {
    // Контроллеры для редактирования
    final startDateController = TextEditingController(text: reminder.startDate);
    final endDateController = TextEditingController(text: reminder.endDate);
    final dosageController = TextEditingController(text: reminder.dosage);

    // Локальная копия времени приёма для редактирования
    List<String> editableTimes = List.from(reminder.times);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Expanded(child: Text(reminder.medicineName)),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Дозировка
                TextField(
                  controller: dosageController,
                  decoration: const InputDecoration(
                    labelText: 'Дозировка',
                    prefixIcon: Icon(Icons.medication),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Период приёма
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startDateController,
                        decoration: const InputDecoration(
                          labelText: 'С',
                          prefixIcon: Icon(Icons.calendar_today),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.datetime,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: endDateController,
                        decoration: const InputDecoration(
                          labelText: 'По',
                          prefixIcon: Icon(Icons.calendar_today),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.datetime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Время приёма
                const Text(
                  'Время приёма:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: editableTimes.asMap().entries.map((entry) {
                    return Chip(
                      label: Text(entry.value),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      onDeleted: () {
                        setDialogState(() {
                          editableTimes.removeAt(entry.key);
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),

                // Добавить время
                TextButton.icon(
                  onPressed: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (time != null) {
                      setDialogState(() {
                        editableTimes.add(
                          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                        );
                      });
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Добавить время'),
                ),

                const SizedBox(height: 16),

                // Прогресс
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: reminder.completedDoses >= reminder.times.length
                        ? Colors.green.withOpacity(0.1)
                        : HimsTheme.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        reminder.completedDoses >= reminder.times.length
                            ? Icons.check_circle
                            : Icons.schedule,
                        color: reminder.completedDoses >= reminder.times.length
                            ? Colors.green
                            : HimsTheme.primaryBlue,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Принято: ${reminder.completedDoses} из ${reminder.times.length}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color:
                              reminder.completedDoses >= reminder.times.length
                              ? Colors.green
                              : HimsTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            if (reminder.completedDoses < reminder.times.length &&
                reminder.isActive)
              ElevatedButton.icon(
                onPressed: () {
                  _markDoseTaken(reminder.id);
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.check),
                label: const Text('Принял сейчас'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              ),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  final index = reminders.indexWhere(
                    (r) => r.id == reminder.id,
                  );
                  if (index != -1) {
                    reminders[index] = reminder.copyWith(
                      dosage: dosageController.text,
                      startDate: startDateController.text,
                      endDate: endDateController.text,
                      times: editableTimes.isNotEmpty
                          ? editableTimes
                          : reminder.times,
                    );
                  }
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Изменения сохранены'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              icon: const Icon(Icons.save),
              label: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (reminders.isEmpty) {
      return _EmptyState(
        icon: LucideIcons.bell,
        title: 'Нет напоминаний',
        subtitle: 'Добавьте первое напоминание о приеме лекарств',
        onAddReminder: () => _showMedicineSelectionDialog(context),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ListView.builder(
        itemCount: reminders.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: MedicineReminderCard(
              reminder: reminders[index],
              onToggle: (isActive) =>
                  _toggleReminder(reminders[index].id, isActive),
              onEdit: () => _showEditDialog(reminders[index]),
              onMarkTaken: () => _markDoseTaken(reminders[index].id),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onAddReminder;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onAddReminder,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: HimsTheme.lightBlue,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 64, color: HimsTheme.primaryBlue),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    HimsTheme.primaryBlue,
                    HimsTheme.secondaryBlue,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: HimsTheme.primaryBlue.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: onAddReminder,
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Добавить напоминание'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: HimsTheme.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
