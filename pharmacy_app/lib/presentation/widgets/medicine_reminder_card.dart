import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/theme/hims_theme.dart';
import '../../data/models/medicine_reminder.dart';

class MedicineReminderCard extends StatelessWidget {
  final MedicineReminder reminder;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback? onMarkTaken;

  const MedicineReminderCard({
    super.key,
    required this.reminder,
    required this.onToggle,
    required this.onEdit,
    this.onMarkTaken,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: HimsTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Status dot
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: reminder.isActive
                        ? HimsTheme.primaryBlue
                        : HimsTheme.grayMedium,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(width: 12),

                // Medicine info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.medicineName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: HimsTheme.black,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${reminder.dosage} • ${reminder.familyMemberText}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: HimsTheme.grayMedium,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Toggle switch
                Transform.scale(
                  scale: 0.8,
                  child: Switch(
                    value: reminder.isActive,
                    onChanged: onToggle,
                    activeColor: HimsTheme.primaryBlue,
                    inactiveThumbColor: HimsTheme.grayMedium,
                    inactiveTrackColor: HimsTheme.white,
                  ),
                ),
              ],
            ),
          ),

          // Details
          Container(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                // Time info
                Row(
                  children: [
                    Icon(
                      LucideIcons.clock,
                      size: 16,
                      color: HimsTheme.grayMedium,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      reminder.times.join(', '),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: HimsTheme.black,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      reminder.frequencyText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: HimsTheme.grayMedium,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Progress indicator - индикатор приема с кнопкой отметки
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: reminder.completedDoses >= reminder.times.length
                        ? Colors.green.withOpacity(0.1)
                        : HimsTheme.primaryBlue.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: reminder.completedDoses >= reminder.times.length
                          ? Colors.green.withOpacity(0.3)
                          : HimsTheme.primaryBlue.withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        reminder.completedDoses >= reminder.times.length
                            ? LucideIcons.checkCircle2
                            : LucideIcons.checkCircle,
                        size: 18,
                        color: reminder.completedDoses >= reminder.times.length
                            ? Colors.green
                            : HimsTheme.primaryBlue,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reminder.completedDoses >= reminder.times.length
                                  ? 'Все дозы приняты!'
                                  : 'Прогресс сегодня',
                              style: TextStyle(
                                fontSize: 12,
                                color:
                                    reminder.completedDoses >=
                                        reminder.times.length
                                    ? Colors.green
                                    : HimsTheme.grayMedium,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: reminder.times.isEmpty
                                          ? 0
                                          : (reminder.completedDoses ?? 0) /
                                                reminder.times.length,
                                      backgroundColor: HimsTheme.grayLight,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        reminder.completedDoses >=
                                                reminder.times.length
                                            ? Colors.green
                                            : HimsTheme.primaryBlue,
                                      ),
                                      minHeight: 8,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${reminder.completedDoses ?? 0} из ${reminder.times.length}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        reminder.completedDoses >=
                                            reminder.times.length
                                        ? Colors.green
                                        : HimsTheme.primaryBlue,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (reminder.completedDoses < reminder.times.length &&
                          reminder.isActive)
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: onMarkTaken,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: HimsTheme.primaryBlue,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.check,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Принял',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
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

                const SizedBox(height: 12),

                // Period info
                Row(
                  children: [
                    Icon(
                      LucideIcons.calendar,
                      size: 16,
                      color: HimsTheme.grayMedium,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${reminder.startDate} — ${reminder.endDate}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: HimsTheme.grayMedium,
                      ),
                    ),
                    const Spacer(),
                    // Edit button - внизу карточки тоже
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onEdit,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: HimsTheme.primaryBlue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.edit3,
                                size: 16,
                                color: HimsTheme.primaryBlue,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Изменить',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: HimsTheme.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
