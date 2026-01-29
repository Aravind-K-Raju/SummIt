import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/gradient_scaffold.dart';
import 'saved_summaries_screen.dart';
import '../services/local_storage_service.dart';
import 'folders_screen.dart';
import '../widgets/file_uploader.dart';
import 'folder_upload_screen.dart';

import 'package:flutter/services.dart';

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
        body = FoldersScreen(
          onBackPressed: () {
            setState(() {
              _currentIndex = 0; // Switch to Home
            });
          },
        );
        break;
      case 2:
        body = SavedSummariesScreen(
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
            const NavigationDestination(
              icon: Icon(Icons.history_rounded, color: AppTheme.textSecondary),
              selectedIcon: Icon(
                Icons.history_rounded,
                color: AppTheme.accentCyan,
              ),
              label: 'Saved',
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textPrimary),
          onPressed: () => SystemNavigator.pop(),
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
            'Add Subject',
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
