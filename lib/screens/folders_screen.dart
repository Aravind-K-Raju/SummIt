import 'package:flutter/material.dart';
import '../models/folder_model.dart';
import '../services/local_storage_service.dart';
import '../theme.dart';
import '../widgets/gradient_scaffold.dart';
import '../widgets/glass_container.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../services/api_service.dart';
import '../models/summary_model.dart';
import 'chat_screen.dart';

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

  void _showDeleteConfirmation(FolderModel folder) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.deepNavy.withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.redAccent.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        title: const Text(
          'Delete Folder',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: Text(
          'Are you sure you want to delete "${folder.name}"?\n\nThis will remove all app-generated data (chats, summaries) but will NOT delete your original files.',
          style: TextStyle(
            color: AppTheme.textSecondary.withValues(alpha: 0.9),
          ),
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
              Navigator.pop(context); // Close dialog
              setState(() => _isLoading = true);
              await _storageService.deleteFolderAndContents(folder.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Deleted "${folder.name}"',
                      style: const TextStyle(color: AppTheme.deepNavy),
                    ),
                    backgroundColor: AppTheme.accentCyan,
                  ),
                );
              }
              _loadFolders();
            },
            child: const Text(
              'Delete',
              style: TextStyle(
                color: Colors.redAccent,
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
                    setState(() => _isLoading = true);
                    try {
                      // 1. Fetch all summaries to get file paths
                      final allSummaries = await _storageService.getSummaries();
                      final folderSummaries = allSummaries
                          .where((s) => folder.summaryIds.contains(s.id))
                          .toList();

                      if (!context.mounted) return;

                      // 2. Prepare files for chat
                      final files = folderSummaries
                          .where((s) => s.filePath != null)
                          .map(
                            (s) => PlatformFile(
                              name: s.fileName,
                              size: 0,
                              path: s.filePath,
                            ),
                          )
                          .toList();

                      final apiService = ApiService();
                      ChatSession chatSession;

                      // 3. Resume or Start Chat
                      if (folder.chatHistory != null &&
                          folder.chatHistory!.isNotEmpty) {
                        final history = folder.chatHistory!.map((msgMap) {
                          final role = msgMap['role'];
                          final parts = (msgMap['parts'] as List)
                              .map((p) => TextPart(p['text']))
                              .toList();
                          return role == 'user'
                              ? Content.multi(parts)
                              : Content.model(parts);
                        }).toList();
                        chatSession = await apiService.resumeChatSession(
                          history,
                        );
                      } else {
                        // Start new multi-file session (even if empty)
                        chatSession = await apiService
                            .startMultiFileChatSession(
                              files,
                              summaryType: SummaryType.detailed,
                            );
                      }

                      if (context.mounted) {
                        setState(() => _isLoading = false);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatScreen(
                              chatSession: chatSession,
                              fileName: folder.name, // Folder Name as Title
                              folder: folder,
                              initialHistory: folder.chatHistory,
                            ),
                          ),
                        ).then((_) => _loadFolders());
                      }
                    } catch (e) {
                      if (context.mounted) {
                        setState(() => _isLoading = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Failed to open chat: $e')),
                        );
                      }
                    }
                  },
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppTheme.accentBlue.withValues(
                                  alpha: 0.1,
                                ),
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
                                color: AppTheme.textSecondary.withValues(
                                  alpha: 0.7,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                            size: 20,
                          ),
                          onPressed: () => _showDeleteConfirmation(folder),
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
