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
import 'chat_screen.dart';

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
  double _uploadProgress = 0.0;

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
        setState(() {
          _isProcessing = true;
          _uploadProgress = 0.0;
        });

        // Start Chat Session
        final apiService = ApiService();
        final chatSession = await apiService.startChatSession(
          file,
          summaryType: SummaryType.detailed, // Default for folder notes
          onProgress: (bytes, totalBytes) {
            if (mounted) {
              setState(() {
                _uploadProgress = bytes / totalBytes;
              });
            }
          },
        );

        // Create persistence record
        final newSummary = SummaryModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          fileName: file.name,
          date: DateTime.now(),
          summaryText: 'Chat started...',
          type: SummaryType.detailed,
          chatHistory: [],
        );

        await _storageService.saveSummary(newSummary);
        await _storageService.addSummaryToFolder(
          widget.folder.id,
          newSummary.id,
        );

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                chatSession: chatSession,
                fileName: file.name,
                folder: widget.folder,
                summaryId: newSummary.id,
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
        setState(() {
          _isProcessing = false;
          _uploadProgress = 0.0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      isLoading: _isProcessing,
      message: 'Analyzing & Adding...',
      progress: _uploadProgress,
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
                          if (summary.chatHistory != null &&
                              summary.chatHistory!.isNotEmpty) {
                            // Restore Chat Session?
                            // We can't fully restore a live Gemini ChatSession object easily without re-initializing context.
                            // However, we can open ChatScreen in 'read-only' mode or better:
                            // Re-initialize logic needed?
                            // The ChatScreen takes a `ChatSession`.
                            // If we want to continue chatting, we need to restart the session with context.
                            // But we don't have the File bytes anymore! (Only file path *if* it persists, but mostly we just have text).
                            // If we just want to VIEW history, we don't need a session.
                            // BUT ChatScreen requires `ChatSession`.
                            // Refactor ChatScreen to make ChatSession nullable?
                            // Or just show SummaryScreen if we can't chat?
                            // User wants "open past folders showed no content".

                            // CRITICAL: We need the original file content to resume chat.
                            // LocalStorage doesn't save the PDF bytes.
                            // We only saved 'summaryText' (which is just a placeholder "Chat started...").
                            // Implication: We might need to save extracted Text content in SummaryModel if we want to resume?
                            // Or just accept that old chats are view-only?

                            // Let's assume for now we modify ChatScreen to support 'view-only' or 'resume-from-text' if we save text.
                            // But wait, `startChatSession` in `ApiService` takes a `PlatformFile` or path.
                            // If we don't have the file, we can't easily resume *context-aware* chat.

                            // Workaround: Modify ChatScreen to handle null session?
                            // Or better: Show SummaryScreen but with a "Show Chat History" option?
                            // The Plan said "Navigate to ChatScreen with loaded history/context".

                            // Let's make ChatScreen accept nullable ChatSession.
                            // If session is null, disable text input?
                            // Or try to reconstruct session from saved text? (We didn't save full text).

                            // For now, let's just open SummaryScreen as before since that's safe,
                            // BUT `SummaryScreen` is not `ChatScreen`.
                            // User wants to see "Chat History".

                            // I will modify ChatScreen to be nullable session.
                          }

                          // Default behavior (keep existing for now to avoid breaking build, need to fix ChatScreen first)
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
