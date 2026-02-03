import 'package:flutter/material.dart';
import '../models/summary_model.dart';
import '../theme.dart';

class SummaryTypeSelector extends StatelessWidget {
  final SummaryType selectedType;
  final ValueChanged<SummaryType> onTypeChanged;

  const SummaryTypeSelector({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Summary Style',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: SummaryType.values.map((type) {
            final isSelected = type == selectedType;
            return ChoiceChip(
              label: Text(_getLabel(type)),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) onTypeChanged(type);
              },
              selectedColor: AppTheme.accentCyan.withValues(alpha: 0.15),
              backgroundColor:
                  AppTheme.glassBackground, // Dark background for unselected
              labelStyle: TextStyle(
                color: isSelected
                    ? AppTheme.accentCyan
                    : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
              side: BorderSide(
                color: isSelected ? AppTheme.accentCyan : AppTheme.glassBorder,
                width: isSelected ? 1.5 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  String _getLabel(SummaryType type) {
    switch (type) {
      case SummaryType.short:
        return 'Short';
      case SummaryType.detailed:
        return 'Detailed';
      case SummaryType.bulletPoints:
        return 'Bullet Points';
      case SummaryType.examOriented:
        return 'Exam Prep';
      case SummaryType.keyConcepts:
        return 'Key Concepts';
    }
  }
}
