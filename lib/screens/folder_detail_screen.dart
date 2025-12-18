import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/folder_model.dart';
import '../models/summary_model.dart';
import '../services/local_storage_service.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/loading_overlay.dart';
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
      child: Scaffold(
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
                child: CircularProgressIndicator(color: AppTheme.glassCyan),
              )
            : _summaries.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.note_add_outlined,
                      size: 64,
                      color: AppTheme.textSecondary.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Empty Folder',
                      style: TextStyle(
                        fontSize: 18,
                        color: AppTheme.textSecondary.withValues(alpha: 0.6),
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
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.glassCyan.withValues(alpha: 0.1),
                        width: 1,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.glassCyan.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.description,
                          color: AppTheme.glassCyan,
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
                          color: AppTheme.textSecondary.withValues(alpha: 0.7),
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
                  );
                },
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addNote,
          backgroundColor: AppTheme.glassCyan,
          foregroundColor: Colors.black,
          icon: const Icon(Icons.add),
          label: const Text('Add Note'),
        ),
      ),
    );
  }
}
