import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../data/app_icons.dart';
import '../data/app_themes.dart';
import '../models/habit.dart';
import 'habit_check.dart';

/// Card de um hábito na lista do dia.
/// Swipe left = deletar, swipe right = editar.
class HabitCard extends StatelessWidget {
  final Habit habit;
  final bool completed;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const HabitCard({
    super.key,
    required this.habit,
    required this.completed,
    required this.onToggle,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  String? get _timeLabel {
    if (!habit.hasReminder) return null;
    final m = habit.reminderMinutes!;
    final h = (m ~/ 60).toString().padLeft(2, '0');
    final min = (m % 60).toString().padLeft(2, '0');
    return '$h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(habit.colorValue);

    return Slidable(
      key: ValueKey(habit.id),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onEdit(),
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: Colors.white,
            icon: Icons.edit_rounded,
            label: 'Editar',
            borderRadius: BorderRadius.circular(20),
          ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onDelete(),
            backgroundColor: const Color(0xFFEF4444),
            foregroundColor: Colors.white,
            icon: Icons.delete_rounded,
            label: 'Excluir',
            borderRadius: BorderRadius.circular(20),
          ),
        ],
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: completed
              ? Color.alphaBlend(
                  color.withValues(alpha: 0.10), theme.cardTheme.color!)
              : theme.cardTheme.color,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: completed
                ? color.withValues(alpha: 0.35)
                : theme.colorScheme.onSurface.withValues(alpha: 0.05),
          ),
          boxShadow: AppThemes.softShadow(theme.brightness, tint: color),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
              child: Row(
                children: [
                  _IconTile(color: color, icon: AppIcons.resolve(habit.emoji)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            decoration: completed
                                ? TextDecoration.lineThrough
                                : null,
                            color: completed
                                ? theme.colorScheme.onSurface
                                    .withValues(alpha: 0.5)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        if (_timeLabel != null) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.45),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _timeLabel!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.45),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  HabitCheck(
                    checked: completed,
                    color: color,
                    onTap: onToggle,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tile quadrado com gradiente da cor do hábito e ícone vetorial centralizado.
class _IconTile extends StatelessWidget {
  final Color color;
  final IconData icon;
  const _IconTile({required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: AppThemes.brandGradient(color),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }
}
