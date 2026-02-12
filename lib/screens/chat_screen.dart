import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/summary_model.dart';
import '../models/folder_model.dart';
import '../theme.dart';
import '../widgets/gradient_scaffold.dart';
import 'summary_screen.dart';
import '../services/local_storage_service.dart';
import 'folder_detail_screen.dart';
import '../widgets/summary_config_dialog.dart';

class ChatScreen extends StatefulWidget {
  final ChatSession? chatSession;
  final String fileName;
  final FolderModel? folder;
  final String? summaryId;
  final List<Map<String, dynamic>>? initialHistory;

  const ChatScreen({
    super.key,
    this.chatSession,
    required this.fileName,
    this.folder,
    this.summaryId,
    this.initialHistory,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Content> _messages = [];
  bool _isTyping = false;
  final LocalStorageService _storageService = LocalStorageService();

  @override
  void initState() {
    super.initState();
    _loadInitialHistory();
  }

  void _loadInitialHistory() {
    if (widget.initialHistory != null) {
      for (var msgMap in widget.initialHistory!) {
        final role = msgMap['role'];
        final parts = (msgMap['parts'] as List)
            .map((p) => TextPart(p['text']))
            .toList(); // Simple reconstruction
        if (role == 'user') {
          _messages.add(Content.multi(parts)); // User
        } else {
          _messages.add(Content.model(parts)); // Model
        }
      }
    }
  }

  Future<void> _updatePersistence() async {
    if (widget.folder != null) {
      await _updateFolderPersistence();
      return;
    }
    if (widget.summaryId == null) return;

    // Convert _messages to simplified history map
    final historyMap = _messages.map((c) {
      return {
        'role': c.role,
        'parts': c.parts
            .whereType<TextPart>()
            .map((p) => {'text': p.text})
            .toList(),
      };
    }).toList();

    await _storageService.updateChatHistory(widget.summaryId!, historyMap);
  }

  Future<void> _manageFiles() async {
    if (widget.folder == null) return;

    // Open Folder Detail in Selection Mode
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            FolderDetailScreen(folder: widget.folder!, isSelectionMode: true),
      ),
    );

    // Handle returned new file
    if (result != null && result is Map && mounted) {
      final summary =
          result['summary']; // SummaryModel (though we might not need full obj)
      final text = result['text'] as String;
      final fileName = summary.fileName;

      if (text.isNotEmpty && widget.chatSession != null) {
        setState(() {
          _isTyping = true;
          // Add a system-like message to UI to indicate update
          _messages.add(
            Content.model([
              TextPart('System Update: Added file "$fileName" to context.'),
            ]),
          );
        });

        try {
          // Send invisible system prompt to update context
          final systemUpdate =
              'System Update: The user has added a new file named "$fileName". Here is its content. Update your context to include this information for future answers.\n\n=== NEW DOCUMENT START: $fileName ===\n$text\n=== NEW DOCUMENT END: $fileName ===';

          // We send this to the model so it "sees" it in history.
          await widget.chatSession!.sendMessage(Content.text(systemUpdate));

          setState(() => _isTyping = false);
          _scrollToBottom();

          // Update Persistence for Folder
          // We need to re-fetch folder to get latest summary IDs if they changed?
          // Actually _manageFiles (FolderDetailScreen) added the summary to folder DB.
          // We just need to update the chat history on the Folder object in DB.

          // Helper to update persistence
          await _updateFolderPersistence();
        } catch (e) {
          debugPrint("Error updating context: $e");
          setState(() => _isTyping = false);
        }
      }
    }
  }

  Future<void> _updateFolderPersistence() async {
    if (widget.folder == null) return;

    final historyMap = _messages.map((c) {
      return {
        'role': c.role,
        'parts': c.parts
            .whereType<TextPart>()
            .map((p) => {'text': p.text})
            .toList(),
      };
    }).toList();

    await _storageService.updateFolderChatHistory(
      widget.folder!.id,
      historyMap,
    );
  }

  Future<void> _sendMessage() async {
    if (_textController.text.trim().isEmpty) return;

    final userMessage = _textController.text.trim();
    _textController.clear();

    setState(() {
      _messages.add(Content.text(userMessage)); // Add to local display list
      _isTyping = true;
    });
    _scrollToBottom();
    _updatePersistence();

    if (widget.chatSession == null) {
      setState(() => _isTyping = false);
      return;
    }

    try {
      final response = await widget.chatSession!.sendMessage(
        Content.text(userMessage),
      );

      if (!mounted) return;

      setState(() {
        if (response.text != null) {
          _messages.add(
            Content.model([TextPart(response.text!)]),
          ); // Add model response
        } else {
          // Handle blocked content or empty response
          _messages.add(
            Content.model([
              TextPart(
                "I couldn't generate a response. The content might be flagged as unsafe or I encountered an error.",
              ),
            ]),
          );
        }
        _isTyping = false;
      });
      _scrollToBottom();
      _updatePersistence();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: $e',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red.withValues(alpha: 0.8),
            behavior: SnackBarBehavior.floating,
          ),
        );
        setState(() => _isTyping = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _generateAndShowSummary() async {
    // Show summary configuration dialog.
    if (widget.folder == null) {
      // Fallback for single file chat (no folder) - just do default detailed
      // or we could show a simpler dialog?
      // For now, let's just stick to detailed if no folder (rare in new flow).
      // actually we can just pass initial type if we want.
      // But the dialog requires a FolderModel.
      // If we are in single-file mode (e.g. Quick Question), we might not have a folder.
      // quick question doesn't have files to select anyway.
      // If we have a file but no folder (legacy?), we can just do detailed.
      _generateSummaryRequest(SummaryType.detailed);
      return;
    }

    final result = await showDialog(
      context: context,
      builder: (context) => SummaryConfigDialog(
        folder: widget.folder!,
        initialType: SummaryType.detailed,
      ),
    );

    if (result != null && result is Map) {
      final type = result['type'] as SummaryType;
      // final selectedFiles = result['selectedFiles'] as List<SummaryModel>;
      // We can use selectedFiles to filter context if we want to be very specific,
      // but the chat session already has the context of all files (or most).
      // However, we should explicitly tell the AI to focus on these files.
      final selectedFiles = result['selectedFiles'] as List<SummaryModel>;

      _generateSummaryRequest(type, selectedFiles: selectedFiles);
    }
  }

  Future<void> _generateSummaryRequest(
    SummaryType type, {
    List<SummaryModel>? selectedFiles,
  }) async {
    setState(() => _isTyping = true);

    if (widget.chatSession == null) {
      setState(() => _isTyping = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No summary generated',
              style: TextStyle(color: AppTheme.deepNavy),
            ),
            backgroundColor: AppTheme.accentCyan,
          ),
        );
      }
      return;
    }

    String prompt = "";

    // Add file focus if selected
    if (selectedFiles != null && selectedFiles.isNotEmpty) {
      final fileNames = selectedFiles.map((s) => '"${s.fileName}"').join(', ');
      prompt += "Focusing ONLY on the following documents: $fileNames.\n\n";
    }

    switch (type) {
      case SummaryType.short:
        prompt += "Please provide a short and concise summary.";
        break;
      case SummaryType.detailed:
        prompt += "Please provide a detailed and comprehensive summary.";
        break;
      case SummaryType.bulletPoints:
        prompt += "Please summarize using bullet points.";
        break;
      case SummaryType.examOriented:
        prompt +=
            "Please provide an exam-oriented summary, focusing on key questions and concepts likely to be tested.";
        break;
      case SummaryType.keyConcepts:
        prompt += "Please list and explain the key concepts and definitions.";
        break;
    }

    try {
      final response = await widget.chatSession!.sendMessage(
        Content.text(prompt),
      );
      if (response.text != null && mounted) {
        setState(() => _isTyping = false); // Stop typing loader

        // Save this summary if we have an ID
        // Note: This overwrites the "Main" summary for this chat (legacy).
        // But requested feature is to save it as a NEW card in history.

        final newSummaryId = DateTime.now().millisecondsSinceEpoch.toString();
        // Create a new SummaryModel for this generation
        String summaryLabel = "Summary (${type.name})";
        if (selectedFiles != null && selectedFiles.isNotEmpty) {
          summaryLabel = selectedFiles.map((f) => f.fileName).join(", ");
        } else if (widget.folder != null) {
          // If no specific selection (all files), use Subject Name or "All Files"
          summaryLabel = "${widget.fileName} Summary";
        }

        final newSummary = SummaryModel(
          id: newSummaryId,
          fileName: summaryLabel, // Updated label
          date: DateTime.now(),
          summaryText: response.text!,
          type: type,
          // We don't necessarily need chat history for a static summary card,
          // or we could link it to current session?
          // Defaulting to empty history for the summary card itself.
          chatHistory: [],
        );

        await _storageService.saveSummary(newSummary);

        if (widget.folder != null) {
          await _storageService.addSavedSummaryToFolder(
            widget.folder!.id,
            newSummaryId,
          );
        }

        // Also update the "current" summary ID if we are in that mode?
        // Valid question. If we just overwrite, we lose the "history" aspect.
        // The user wants a history of cards.
        // So we just saved it to the folder's savedSummaryIds.

        // Ensure UI updates if needed (e.g. if we show a count)

        if (!mounted) return;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SummaryScreen(summary: response.text!),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Failed to generate summary: $e",
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red.withValues(alpha: 0.8),
            behavior: SnackBarBehavior.floating,
          ),
        );
        setState(() => _isTyping = false);
      }
    }
  }

  Future<void> _saveChatToFolder() async {
    final TextEditingController controller = TextEditingController();
    final String? folderName = await showDialog<String>(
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
          'Save Chat to New Folder',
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
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text(
              'Save',
              style: TextStyle(
                color: AppTheme.accentCyan,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (folderName == null || folderName.isEmpty) return;

    setState(() => _isTyping = true);
    try {
      // 1. Create Folder
      final newFolder = await _storageService.createFolder(folderName);

      // 2. Prepare History
      final historyMap = _messages.map((c) {
        return {
          'role': c.role,
          'parts': c.parts
              .whereType<TextPart>()
              .map((p) => {'text': p.text})
              .toList(),
        };
      }).toList();

      // 3. Save History to Folder
      await _storageService.updateFolderChatHistory(newFolder.id, historyMap);

      if (mounted) {
        setState(() => _isTyping = false);

        // 4. Navigate to the new Folder's ChatScreen (replace current)
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              chatSession: widget.chatSession, // Reuse session
              fileName: newFolder.name,
              folder: newFolder,
              initialHistory: _messages
                  .map(
                    (c) => {
                      'role': c.role,
                      'parts': c.parts
                          .whereType<TextPart>()
                          .map((p) => {'text': p.text})
                          .toList(),
                    },
                  )
                  .toList(),
            ),
          ),
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chat saved to "${newFolder.name}"'),
            backgroundColor: AppTheme.accentCyan,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isTyping = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to save chat: $e')));
      }
    }
  }

  Future<void> _showSavedSummaries() async {
    if (widget.folder == null) return;

    // Fetch fresh folder to get updated IDs
    final folders = await _storageService.getFolders();
    final freshFolder = folders.firstWhere(
      (f) => f.id == widget.folder!.id,
      orElse: () => widget.folder!,
    );

    final savedIds = freshFolder.savedSummaryIds ?? [];
    if (savedIds.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No summary generated')));
      }
      return;
    }

    final allSummaries = await _storageService.getSummaries();
    final savedSummaries = allSummaries
        .where((s) => savedIds.contains(s.id))
        .toList();

    // Sort by date desc
    savedSummaries.sort((a, b) => b.date.compareTo(a.date));

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.deepNavy.withValues(alpha: 0.95),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Saved Summaries',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: savedSummaries.length,
                itemBuilder: (context, index) {
                  final summary = savedSummaries[index];
                  return Card(
                    color: AppTheme.accentCyan.withValues(alpha: 0.1),
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: AppTheme.accentCyan.withValues(alpha: 0.3),
                      ),
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.description,
                        color: AppTheme.accentCyan,
                      ),
                      title: Text(
                        summary.fileName,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        summary.date.toString().split('.')[0],
                        style: TextStyle(
                          color: AppTheme.textSecondary.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context); // Close sheet
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                SummaryScreen(summary: summary.summaryText),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          widget.fileName,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (widget.summaryId != null || widget.folder != null)
            IconButton(
              icon: const Icon(
                Icons.history_edu, // History icon
                color: AppTheme.accentCyan,
              ),
              tooltip: 'Saved Summaries',
              onPressed: () => _showSavedSummaries(),
            ),
          if (widget.folder == null)
            IconButton(
              icon: const Icon(Icons.save_outlined, color: AppTheme.accentCyan),
              tooltip: 'Save Chat to Folder',
              onPressed: () => _saveChatToFolder(),
            )
          else
            IconButton(
              icon: const Icon(
                Icons.summarize_outlined,
                color: AppTheme.accentCyan,
              ),
              tooltip: 'Configure Summary',
              onPressed: () => _generateAndShowSummary(),
            ),
          if (widget.folder != null)
            IconButton(
              icon: const Icon(
                Icons.folder_open_rounded,
                color: AppTheme.accentCyan,
              ),
              tooltip: 'Manage Files',
              onPressed: _manageFiles,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message.role == 'user';
                final text = message.parts
                    .whereType<TextPart>()
                    .map((e) => e.text)
                    .join('');

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.8,
                    ),
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppTheme.accentCyan.withValues(alpha: 0.2)
                          : AppTheme.deepNavy.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(16).copyWith(
                        bottomRight: isUser ? const Radius.circular(0) : null,
                        bottomLeft: !isUser ? const Radius.circular(0) : null,
                      ),
                      border: Border.all(
                        color: AppTheme.accentCyan.withValues(alpha: 0.1),
                      ),
                    ),
                    child: MarkdownBody(
                      data: text,
                      styleSheet: MarkdownStyleSheet(
                        p: const TextStyle(color: AppTheme.textPrimary),
                        strong: const TextStyle(
                          color: AppTheme.accentCyan,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isTyping)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(
                color: AppTheme.accentCyan,
                backgroundColor: Colors.transparent,
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.deepNavy.withValues(alpha: 0.9),
              border: Border(
                top: BorderSide(
                  color: AppTheme.accentCyan.withValues(alpha: 0.2),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    enabled: widget.chatSession != null,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      hintText: widget.chatSession != null
                          ? (widget.summaryId != null || widget.folder != null
                                ? 'Ask about this PDF...'
                                : 'Ask anything...')
                          : 'Chat history (Read Only)',
                      hintStyle: TextStyle(
                        color: AppTheme.textSecondary.withValues(alpha: 0.5),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: AppTheme.accentCyan.withValues(alpha: 0.3),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: AppTheme.accentCyan.withValues(alpha: 0.3),
                        ),
                      ),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: AppTheme.textSecondary.withValues(alpha: 0.1),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: AppTheme.accentCyan,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.black.withValues(alpha: 0.2),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: widget.chatSession != null ? _sendMessage : null,
                  icon: const Icon(Icons.send_rounded),
                  color: widget.chatSession != null
                      ? AppTheme.accentCyan
                      : AppTheme.textSecondary,
                  style: IconButton.styleFrom(
                    backgroundColor: widget.chatSession != null
                        ? AppTheme.accentCyan.withValues(alpha: 0.1)
                        : Colors.transparent,
                    padding: const EdgeInsets.all(12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
