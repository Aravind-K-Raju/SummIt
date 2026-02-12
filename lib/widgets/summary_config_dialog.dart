import 'package:flutter/material.dart';
import '../models/folder_model.dart';
import '../models/summary_model.dart';
import '../services/local_storage_service.dart';
import '../theme.dart';
import 'glass_container.dart';

class SummaryConfigDialog extends StatefulWidget {
  final FolderModel folder;
  final SummaryType initialType;

  const SummaryConfigDialog({
    super.key,
    required this.folder,
    this.initialType = SummaryType.detailed,
  });

  @override
  State<SummaryConfigDialog> createState() => _SummaryConfigDialogState();
}

class _SummaryConfigDialogState extends State<SummaryConfigDialog> {
  final LocalStorageService _storageService = LocalStorageService();
  List<SummaryModel> _folderSummaries = [];
  final Set<String> _selectedSummaryIds = {};
  late SummaryType _selectedType;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _loadSummaries();
  }

  Future<void> _loadSummaries() async {
    setState(() => _isLoading = true);
    // Fetch fresh folder to ensure ids are correct
    final folders = await _storageService.getFolders();
    final freshFolder = folders.firstWhere(
      (f) => f.id == widget.folder.id,
      orElse: () => widget.folder,
    );

    final allSummaries = await _storageService.getSummaries();
    final filtered = allSummaries
        .where((s) => freshFolder.summaryIds.contains(s.id))
        .toList();

    if (mounted) {
      setState(() {
        _folderSummaries = filtered;
        // Select all by default
        _selectedSummaryIds.addAll(filtered.map((s) => s.id));
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.deepNavy.withValues(alpha: 0.95),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: AppTheme.accentCyan.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      title: const Text(
        'Configure Summary',
        style: TextStyle(color: AppTheme.textPrimary),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: _isLoading
            ? const SizedBox(
                height: 100,
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.accentCyan),
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Select Files:',
                      style: TextStyle(
                        color: AppTheme.accentCyan,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_folderSummaries.isEmpty)
                      const Text(
                        'No files in this folder.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      )
                    else
                      ..._folderSummaries.map((summary) {
                        final isSelected = _selectedSummaryIds.contains(
                          summary.id,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: GlassContainer(
                            radius: 12,
                            opacity: isSelected ? 0.1 : 0.05,
                            border: isSelected
                                ? Border.all(
                                    color: AppTheme.accentCyan.withValues(
                                      alpha: 0.5,
                                    ),
                                  )
                                : null,
                            child: CheckboxListTile(
                              title: Text(
                                summary.fileName,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 14,
                                ),
                              ),
                              value: isSelected,
                              activeColor: AppTheme.accentCyan,
                              checkColor: Colors.black,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              dense: true,
                              onChanged: (bool? value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedSummaryIds.add(summary.id);
                                  } else {
                                    _selectedSummaryIds.remove(summary.id);
                                  }
                                });
                              },
                            ),
                          ),
                        );
                      }),
                    const SizedBox(height: 24),
                    const Text(
                      'Select Style:',
                      style: TextStyle(
                        color: AppTheme.accentCyan,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SummaryType.values.map((type) {
                        final isSelected = _selectedType == type;
                        return ChoiceChip(
                          label: Text(
                            _getSummaryTypeLabel(type),
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.black
                                  : AppTheme.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppTheme.accentCyan,
                          backgroundColor: AppTheme.accentCyan.withValues(
                            alpha: 0.1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                              color: isSelected
                                  ? Colors.transparent
                                  : AppTheme.accentCyan.withValues(alpha: 0.3),
                            ),
                          ),
                          onSelected: (bool selected) {
                            if (selected) {
                              setState(() => _selectedType = type);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: AppTheme.textSecondary.withValues(alpha: 0.7),
            ),
          ),
        ),
        TextButton(
          onPressed: _selectedSummaryIds.isEmpty
              ? null
              : () {
                  // Get selected file names/contents
                  final selectedFiles = _folderSummaries
                      .where((s) => _selectedSummaryIds.contains(s.id))
                      .toList();
                  Navigator.pop(context, {
                    'type': _selectedType,
                    'selectedFiles': selectedFiles,
                  });
                },
          child: Text(
            'Generate',
            style: TextStyle(
              color: _selectedSummaryIds.isEmpty
                  ? AppTheme.textSecondary
                  : AppTheme.accentCyan,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  String _getSummaryTypeLabel(SummaryType type) {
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
