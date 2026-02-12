import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/summary_model.dart';
import '../models/folder_model.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/file_preview_card.dart';
import '../widgets/pdf_picker.dart';
import '../widgets/summary_type_selector.dart';
import '../screens/chat_screen.dart';

class FileUploader extends StatefulWidget {
  final FolderModel? folder;
  final VoidCallback? onSwitchToSaved;
  final Widget? footerContent;

  const FileUploader({
    super.key,
    this.folder,
    this.onSwitchToSaved,
    this.footerContent,
  });

  @override
  State<FileUploader> createState() => _FileUploaderState();
}

class _FileUploaderState extends State<FileUploader> {
  PlatformFile? _selectedFile;
  bool _isLoading = false;
  SummaryType _selectedType = SummaryType.short;

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        setState(() {
          _selectedFile = result.files.first;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error picking file: $e')));
    }
  }

  void _removeFile() {
    setState(() {
      _selectedFile = null;
    });
  }

  double _uploadProgress = 0.0;

  Future<void> _startAnalysis() async {
    if (_selectedFile == null) return;

    setState(() {
      _isLoading = true;
      _uploadProgress = 0.0;
    });

    try {
      final apiService = ApiService();
      // Start Chat Session
      final chatSession = await apiService.startChatSession(
        _selectedFile!,
        summaryType: _selectedType,
        onProgress: (bytes, totalBytes) {
          if (mounted) {
            setState(() {
              _uploadProgress = bytes / totalBytes;
            });
          }
        },
      );

      if (!mounted) return;

      String? summaryId;
      if (widget.folder != null) {
        // Create initial placeholder summary for persistence
        final newSummary = SummaryModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          fileName: _selectedFile!.name,
          date: DateTime.now(),
          summaryText: 'Chat started...', // Placeholder
          type: _selectedType,
          chatHistory:
              [], // Initial history is empty list, ApiService handles system prompt
          filePath: _selectedFile!.path,
        );

        final storage = LocalStorageService();
        await storage.saveSummary(newSummary);
        await storage.addSummaryToFolder(widget.folder!.id, newSummary.id);
        summaryId = newSummary.id;
      }

      if (!mounted) return;

      // Navigate to Chat Screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            chatSession: chatSession,
            fileName: _selectedFile!.name,
            folder: widget.folder,
            summaryId: summaryId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error analyzing file: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _uploadProgress = 0.0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Text(
            widget.folder != null
                ? 'Upload notes to\n${widget.folder!.name}'
                : 'Upload your notes and get\ninstant summaries.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w400,
              color: AppTheme.textPrimary.withValues(alpha: 0.8),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 40),
          SummaryTypeSelector(
            selectedType: _selectedType,
            onTypeChanged: (type) {
              setState(() {
                _selectedType = type;
              });
            },
          ),
          const SizedBox(height: 24),
          if (_selectedFile != null)
            FilePreviewCard(file: _selectedFile!, onRemove: _removeFile)
          else
            PdfPicker(
              selectedFile: _selectedFile,
              onPickFile: _pickFile,
              onRemoveFile: _removeFile,
            ),
          const SizedBox(height: 40),
          CustomButton(
            text: _isLoading ? 'Summarizing...' : 'Summarize Notes',
            onPressed: (_selectedFile != null && !_isLoading)
                ? _startAnalysis
                : null,
            isLoading: _isLoading,
          ),
          if (_isLoading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: _uploadProgress,
              backgroundColor: AppTheme.accentCyan.withValues(alpha: 0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppTheme.accentCyan,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Uploading: ${(_uploadProgress * 100).toInt()}%',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary.withValues(alpha: 0.8),
                fontSize: 12,
              ),
            ),
          ],
          if (widget.footerContent != null) ...[
            const SizedBox(height: 24),
            widget.footerContent!,
          ],
        ],
      ),
    );
  }
}
