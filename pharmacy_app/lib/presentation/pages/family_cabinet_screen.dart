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
      backgroundColor: HimsTheme.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Семейная аптечка',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: HimsTheme.black,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Управляйте напоминаниями о приеме лекарств',
                    style: TextStyle(
                      fontSize: 16,
                      color: HimsTheme.grayMedium,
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
    reminders = [
      MedicineReminder(
        id: '1',
        medicineName: 'Ибупрофен',
        dosage: '400мг',
        times: ['08:00', '20:00'],
        startDate: '01.03.2026',
        endDate: '15.03.2026',
        isActive: true,
        familyMember: 'Мама',
        completedDoses: 1,
      ),
      MedicineReminder(
        id: '2',
        medicineName: 'Парацетамол',
        dosage: '500мг',
        times: ['09:00', '21:00'],
        startDate: '05.03.2026',
        endDate: '10.03.2026',
        isActive: false,
        familyMember: 'Папа',
        completedDoses: 0,
      ),
      MedicineReminder(
        id: '3',
        medicineName: 'Витамин D',
        dosage: '1000 МЕ',
        times: ['10:00'],
        startDate: '01.03.2026',
        endDate: '31.03.2026',
        isActive: true,
        familyMember: 'Ребенок',
        completedDoses: 1,
      ),
    ];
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

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: HimsTheme.primaryBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(40),
              ),
              child: Icon(icon, size: 40, color: HimsTheme.primaryBlue),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: HimsTheme.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 16,
                color: HimsTheme.grayMedium,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
