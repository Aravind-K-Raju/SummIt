import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/pdf_picker.dart';
import '../widgets/loading_overlay.dart';
import '../widgets/summary_type_selector.dart';
import '../widgets/file_preview_card.dart';
import 'summary_screen.dart';
import 'saved_summaries_screen.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../models/summary_model.dart';
import 'folders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    Widget body;
    switch (_currentIndex) {
      case 0:
        body = _HomeContent(
          onSwitchToSaved: () {
            setState(() {
              _currentIndex = 2; // Switch to Saved
            });
          },
        );
        break;
      case 1:
        body = const FoldersScreen();
        break;
      case 2:
        body = const SavedSummariesScreen();
        break;
      default:
        body = const SizedBox.shrink();
    }

    // Direct check for body if switch creates issues with variable scope in simple replace
    if (_currentIndex == 0) {
      body = _HomeContent(
        onSwitchToSaved: () {
          setState(() {
            _currentIndex = 2;
          });
        },
      );
    } else if (_currentIndex == 1) {
      body = const FoldersScreen();
    } else {
      body = const SavedSummariesScreen();
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Folders',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'Saved',
          ),
        ],
      ),
    );
  }
}

class _HomeContent extends StatefulWidget {
  final VoidCallback? onSwitchToSaved;

  const _HomeContent({this.onSwitchToSaved});

  @override
  State<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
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

      // Save locally
      final summaryModel = SummaryModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fileName: _selectedFile!.name,
        date: DateTime.now(),
        summaryText: summaryText,
        type: _selectedType,
      );
      await LocalStorageService().saveSummary(summaryModel);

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
    return LoadingOverlay(
      isLoading: _isLoading,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('SummIt'),
          centerTitle: true,
          backgroundColor: AppTheme.backgroundColor,
          elevation: 0,
          titleTextStyle: const TextStyle(
            color: AppTheme.primaryColor,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              const Text(
                'Upload your notes and get\ninstant summaries.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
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
                text: 'Summarize Notes',
                onPressed: _selectedFile != null ? _summarizeNotes : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
