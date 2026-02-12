import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/gradient_scaffold.dart';
import '../services/local_storage_service.dart';
import 'folders_screen.dart';
import '../widgets/file_uploader.dart';
import 'folder_upload_screen.dart';
import '../services/api_service.dart';
import '../models/summary_model.dart';
import 'chat_screen.dart';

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
          onSwitchToSaved: () {}, // No-op or remove usage
        );
        break;
      case 1:
        body = FoldersScreen(
          onBackPressed: () {
            setState(() {
              _currentIndex = 0; // Switch to Home
            });
          },
        );
        break;
      default:
        body = const SizedBox.shrink();
    }

    return GradientScaffold(
      body: body,
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: AppTheme.accentCyan,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              );
            }
            return TextStyle(
              color: AppTheme.textSecondary.withValues(alpha: 0.7),
              fontWeight: FontWeight.w500,
              fontSize: 12,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          backgroundColor: AppTheme.deepNavy.withValues(alpha: 0.5),
          indicatorColor: AppTheme.accentCyan.withValues(alpha: 0.2),
          elevation: 0,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_rounded, color: AppTheme.textSecondary),
              selectedIcon: Icon(
                Icons.home_rounded,
                color: AppTheme.accentCyan,
              ),
              label: 'Home',
            ),
            const NavigationDestination(
              icon: Icon(Icons.folder_rounded, color: AppTheme.textSecondary),
              selectedIcon: Icon(
                Icons.folder_rounded,
                color: AppTheme.accentCyan,
              ),
              label: 'Folders',
            ),
          ],
        ),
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
  bool _isLoadingChat = false;

  Future<void> _startQuickChat() async {
    setState(() => _isLoadingChat = true);
    try {
      final apiService = ApiService();
      final session = await apiService.startChatSession(
        null, // No file for quick questions
        summaryType: SummaryType.short,
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                ChatScreen(chatSession: session, fileName: 'General Chat'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start chat: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingChat = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('SummIt'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
      body: Center(
        child: _isLoadingChat
            ? const CircularProgressIndicator(color: AppTheme.accentCyan)
            : Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildOptionCard(
                      context,
                      title: 'Add Subject',
                      icon: Icons.upload_file_rounded,
                      description: 'Upload notes & create subjects',
                      color: AppTheme.accentBlue,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => _SubjectCreationView(
                              onSwitchToSaved: widget.onSwitchToSaved,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    _buildOptionCard(
                      context,
                      title: 'Quick Questions',
                      icon: Icons.chat_bubble_outline_rounded,
                      description: 'Ask anything without a file',
                      color: AppTheme.accentCyan,
                      onTap: _startQuickChat,
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.glassBackground, // Use glass background
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      color: AppTheme.textSecondary.withValues(alpha: 0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppTheme.textSecondary.withValues(alpha: 0.5),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectCreationView extends StatefulWidget {
  final VoidCallback? onSwitchToSaved;

  const _SubjectCreationView({this.onSwitchToSaved});

  @override
  State<_SubjectCreationView> createState() => _SubjectCreationViewState();
}

class _SubjectCreationViewState extends State<_SubjectCreationView> {
  final LocalStorageService _storageService = LocalStorageService();

  Future<void> _createSubject() async {
    final TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.deepNavy.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: AppTheme.accentCyan.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        title: const Text(
          'New Subject',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Subject Name',
            hintStyle: TextStyle(
              color: AppTheme.textSecondary.withValues(alpha: 0.7),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: AppTheme.accentCyan.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppTheme.accentCyan, width: 2),
            ),
          ),
          style: const TextStyle(color: AppTheme.textPrimary),
          autofocus: true,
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
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                final folder = await _storageService.createFolder(
                  controller.text.trim(),
                );
                if (context.mounted) {
                  Navigator.pop(context); // Close dialog
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FolderUploadScreen(folder: folder),
                    ),
                  );
                }
              }
            },
            child: const Text(
              'Create & Upload',
              style: TextStyle(
                color: AppTheme.accentCyan,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Add Subject'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FileUploader(
        onSwitchToSaved: widget.onSwitchToSaved,
        footerContent: ElevatedButton.icon(
          onPressed: _createSubject,
          icon: const Icon(
            Icons.create_new_folder_outlined,
            color: Colors.black,
          ),
          label: const Text(
            'Create New Subject',
            style: TextStyle(
              color: Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accentCyan,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 4,
            shadowColor: AppTheme.accentCyan.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}
