import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/folder_model.dart';
import '../models/summary_model.dart';
import '../services/local_storage_service.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/glass_container.dart';
import 'summary_screen.dart';
import 'dart:io';
import 'package:read_pdf_text/read_pdf_text.dart';
import 'chat_screen.dart';

class FolderDetailScreen extends StatefulWidget {
  final FolderModel folder;
  final String? autoOpenSummaryId;
  final bool isSelectionMode;

  const FolderDetailScreen({
    super.key,
    required this.folder,
    this.autoOpenSummaryId,
    this.isSelectionMode = false,
  });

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

    // 1. Fetch fresh folder data to get updated summaryIds
    final allFolders = await _storageService.getFolders();
    final freshFolder = allFolders.firstWhere(
      (f) => f.id == widget.folder.id,
      orElse: () =>
          widget.folder, // Fallback (shouldn't happen if folder exists)
    );

    // 2. Fetch all summaries
    final allSummaries = await _storageService.getSummaries();

    if (!mounted) return;

    // 3. Filter using the FRESH folder's summaryIds
    final folderSummaries = allSummaries
        .where((s) => freshFolder.summaryIds.contains(s.id))
        .toList();

    setState(() {
      _summaries = folderSummaries;
      _isLoading = false;
    });

    if (widget.autoOpenSummaryId != null) {
      final summaryToOpen = _summaries.firstWhere(
        (s) => s.id == widget.autoOpenSummaryId,
        orElse: () => SummaryModel(
          id: '',
          fileName: '',
          date: DateTime.now(),
          summaryText: '',
          type: SummaryType.short,
        ),
      );

      if (summaryToOpen.id.isNotEmpty && mounted) {
        // Trigger open logic
        // We need to wait a frame or call it directly.
        // Since we are in data loading, better to do it carefully.
        // Use a post-frame callback or just call a method.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _openSummaryChat(summaryToOpen);
        });
      }
    }
  }

  Future<void> _openSummaryChat(SummaryModel summary) async {
    if (summary.chatHistory != null && summary.chatHistory!.isNotEmpty) {
      try {
        setState(() => _isLoading = true);
        // Reconstruct history
        final history = summary.chatHistory!.map((msgMap) {
          final role = msgMap['role'];
          final parts = (msgMap['parts'] as List)
              .map((p) => TextPart(p['text']))
              .toList();
          return role == 'user' ? Content.multi(parts) : Content.model(parts);
        }).toList();

        final apiService = ApiService();
        final chatSession = await apiService.resumeChatSession(history);

        if (mounted) {
          setState(() => _isLoading = false);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                chatSession: chatSession,
                fileName: summary.fileName,
                folder: widget.folder,
                summaryId: summary.id,
                initialHistory: summary.chatHistory,
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to resume chat: $e')));
        }
      }
    } else if (summary.filePath != null && summary.filePath!.isNotEmpty) {
      // History missing but file path exists -> Start new session
      setState(() => _isLoading = true);
      try {
        final apiService = ApiService();
        // Create PlatformFile from path
        final platformFile = PlatformFile(
          name: summary.fileName,
          size: 0,
          path: summary.filePath,
        );

        final chatSession = await apiService.startChatSession(
          platformFile,
          summaryType: summary.type,
        );

        if (mounted) {
          setState(() => _isLoading = false);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ChatScreen(
                chatSession: chatSession,
                fileName: summary.fileName,
                folder: widget.folder,
                summaryId: summary.id,
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to restart chat: $e')));
        }
      }
    } else {
      // Fallback
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SummaryScreen(
            summary: summary.summaryText,
            initialSummary: summary,
          ),
        ),
      );
    }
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
          filePath: file.path,
        );

        await _storageService.saveSummary(newSummary);
        await _storageService.addSummaryToFolder(
          widget.folder.id,
          newSummary.id,
        );

        if (widget.isSelectionMode) {
          // In selection mode, we just return the new summary/file info and exit
          // We need to extract text here or let ChatScreen do it?
          // ChatScreen expects text to inject. We can extract here or there.
          // Let's do it here to keep ChatScreen UI free of heavy lifting if possible?
          // Actually user said: "Navigator.pop(context, result) returning the FileModel AND the extractedText."
          // So we should extract here.

          String extractedText = '';
          try {
            if (file.name.toLowerCase().endsWith('.pdf')) {
              extractedText = await ReadPdfText.getPDFtext(file.path!);
            } else {
              extractedText = await File(file.path!).readAsString();
            }
          } catch (e) {
            debugPrint("Error extracting text for chat injection: $e");
          }

          if (mounted) {
            Navigator.pop(context, {
              'summary': newSummary,
              'text': extractedText,
            });
          }
          return;
        }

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
                        onTap: widget.isSelectionMode
                            ? null // Disable opening individual chat in selection mode
                            : () => _openSummaryChat(summary),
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
            'Add File', // Changed from 'Add Note'
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
