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
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: SummaryType.values.map((type) {
            final isSelected = type == selectedType;
            return ChoiceChip(
              label: Text(_getLabel(type)),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) onTypeChanged(type);
              },
              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.1),
              backgroundColor: AppTheme.surfaceColor.withValues(alpha: 0.7),
              labelStyle: TextStyle(
                color: isSelected
                    ? AppTheme.primaryColor
                    : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              side: BorderSide(
                color: isSelected
                    ? AppTheme.primaryColor
                    : AppTheme.textSecondary.withValues(alpha: 0.2),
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
