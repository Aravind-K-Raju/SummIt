import 'package:flutter/material.dart';
import '../models/folder_model.dart';
import '../services/local_storage_service.dart';
import '../theme.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/glass_container.dart';
import 'folder_detail_screen.dart';

class FoldersScreen extends StatefulWidget {
  final VoidCallback? onBackPressed;
  const FoldersScreen({super.key, this.onBackPressed});

  @override
  State<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends State<FoldersScreen> {
  final LocalStorageService _storageService = LocalStorageService();
  List<FolderModel> _folders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFolders();
  }

  Future<void> _loadFolders() async {
    setState(() => _isLoading = true);
    final folders = await _storageService.getFolders();
    setState(() {
      _folders = folders;
      _isLoading = false;
    });
  }

  Future<void> _createFolder(String name) async {
    if (name.trim().isEmpty) return;
    await _storageService.createFolder(name);
    _loadFolders();
  }

  void _showCreateFolderDialog() {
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
          'New Folder',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Folder Name',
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
            onPressed: () {
              _createFolder(controller.text);
              Navigator.pop(context);
            },
            child: const Text(
              'Create',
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
    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Folders'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: const IconThemeData(color: AppTheme.textPrimary),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textPrimary),
          onPressed: widget.onBackPressed ?? () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accentCyan),
            )
          : _folders.isEmpty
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
                      Icons.folder_open_rounded,
                      size: 64,
                      color: AppTheme.accentCyan.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No folders yet',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppTheme.textSecondary.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create a folder to organize your notes',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.0,
              ),
              itemCount: _folders.length,
              itemBuilder: (context, index) {
                final folder = _folders[index];
                return GlassContainer(
                  radius: 24,
                  opacity: 0.05,
                  onTap: () async {
                    if (folder.summaryIds.length == 1) {
                      // Auto-open the single file's chat
                      // We need to fetch the summary details first to know file path/history
                      // This might require a small refactor or we can quick-fetch.
                      // Since we don't have the summary object here, we have to load it.
                      // Loading all summaries might be heavy?
                      // Let's just go to FolderDetail for now as "Auto-open" might be confusing navigation-wise
                      // if user wants to delete the file or see details.
                      // BUT request was "folder card... should directly load the previous chat".
                      // So we MUST implement it.

                      // Fetch summaries to find the one.
                      final allSummaries = await _storageService.getSummaries();
                      if (!context.mounted) return;
                      try {
                        final summary = allSummaries.firstWhere(
                          (s) => s.id == folder.summaryIds.first,
                        );

                        // Trigger "Open Chat" logic (duplicated from FolderDetailScreen, ideally refactor to helper)
                        // For simplicity/robustness, let's navigate to FolderDetailScreen and then
                        // maybe auto-trigger? OR just duplicate logic.
                        // Duplicating logic here requires Context and State management for loading.
                        // Better approach: Pass a flag to FolderDetailScreen to auto-open?
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FolderDetailScreen(
                              folder: folder,
                              autoOpenSummaryId: summary.id,
                            ),
                          ),
                        ).then((_) => _loadFolders());
                        return;
                      } catch (e) {
                        // Summary not found, fall through to normal open
                      }
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            FolderDetailScreen(folder: folder),
                      ),
                    ).then((_) => _loadFolders());
                  },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.accentBlue.withValues(alpha: 0.1),
                        ),
                        child: const Icon(
                          Icons.folder_rounded,
                          size: 40,
                          color: AppTheme.accentCyan,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        folder.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${folder.summaryIds.length} items',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateFolderDialog,
        backgroundColor: AppTheme.accentCyan,
        foregroundColor: Colors.black,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.create_new_folder_outlined),
      ),
    );
  }
}
