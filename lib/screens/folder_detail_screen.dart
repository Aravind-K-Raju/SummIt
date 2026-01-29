import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/folder_model.dart';
import '../models/summary_model.dart';
import '../services/local_storage_service.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/glass_container.dart';
import 'summary_screen.dart';

class FolderDetailScreen extends StatefulWidget {
  final FolderModel folder;

  const FolderDetailScreen({super.key, required this.folder});

  @override
  State<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends State<FolderDetailScreen> {
  final LocalStorageService _storageService = LocalStorageService();
  List<SummaryModel> _summaries = [];
  bool _isLoading = true;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadSummaries();
  }

  Future<void> _loadSummaries() async {
    setState(() => _isLoading = true);
    final allSummaries = await _storageService.getSummaries();
    // Filter by IDs in the folder
    final folderSummaries = allSummaries
        .where((s) => widget.folder.summaryIds.contains(s.id))
        .toList();

    setState(() {
      _summaries = folderSummaries;
      _isLoading = false;
    });
  }

  Future<void> _addNote() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        final file = result.files.first;
        setState(() => _isProcessing = true);

        // Summarize
        final apiService = ApiService();
        final summaryText = await apiService.summarizeFile(file);

        // Save Summary Global
        final summaryModel = SummaryModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          fileName: file.name,
          date: DateTime.now(),
          summaryText: summaryText,
          type: SummaryType.short, // Default or prompt user? Default for now
        );
        await _storageService.saveSummary(summaryModel);

        // Add to Folder
        await _storageService.addSummaryToFolder(
          widget.folder.id,
          summaryModel.id,
        );

        if (mounted) {
          // Go to Summary View
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SummaryScreen(
                summary: summaryText,
                initialSummary: summaryModel,
              ),
            ),
          );
          _loadSummaries(); // Refresh list on return (though push blocks?)
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error adding note: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      isLoading: _isProcessing,
      message: 'Analyzing & Adding...',
      child: GradientScaffold(
        appBar: AppBar(
          title: Text(widget.folder.name),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          titleTextStyle: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.accentCyan),
              )
            : _summaries.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.accentCyan.withValues(alpha: 0.1),
                      ),
                      child: Icon(
                        Icons.note_add_rounded,
                        size: 64,
                        color: AppTheme.accentCyan.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Empty Folder',
                      style: TextStyle(
                        fontSize: 18,
                        color: AppTheme.textSecondary.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add a note to get started',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _summaries.length,
                itemBuilder: (context, index) {
                  final summary = _summaries[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassContainer(
                      radius: 16,
                      opacity: 0.05,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.accentCyan.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.description_rounded,
                            color: AppTheme.accentCyan,
                          ),
                        ),
                        title: Text(
                          summary.fileName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          summary.date.toString().split(' ')[0],
                          style: TextStyle(
                            color: AppTheme.textSecondary.withValues(
                              alpha: 0.7,
                            ),
                          ),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SummaryScreen(
                                summary: summary.summaryText,
                                initialSummary: summary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addNote,
          backgroundColor: AppTheme.accentCyan,
          foregroundColor: Colors.black,
          elevation: 0,
          highlightElevation: 0,
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'Add Note',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
