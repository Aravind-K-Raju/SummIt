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
import '../screens/summary_screen.dart';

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

  Future<void> _summarizeNotes() async {
    if (_selectedFile == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final apiService = ApiService();
      final summaryText = await apiService.summarizeFile(_selectedFile!);
      final storageService = LocalStorageService();

      // Save locally
      final summaryModel = SummaryModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fileName: _selectedFile!.name,
        date: DateTime.now(),
        summaryText: summaryText,
        type: _selectedType,
      );
      await storageService.saveSummary(summaryModel);

      // If, in a folder, add to folder
      if (widget.folder != null) {
        await storageService.addSummaryToFolder(
          widget.folder!.id,
          summaryModel.id,
        );
      }

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              SummaryScreen(summary: summaryText, initialSummary: summaryModel),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error summarizing notes: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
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
                ? _summarizeNotes
                : null,
            isLoading: _isLoading,
          ),
          if (widget.footerContent != null) ...[
            const SizedBox(height: 24),
            widget.footerContent!,
          ],
        ],
      ),
    );
  }
}
