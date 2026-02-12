import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/folder_model.dart';
import '../theme.dart';
import '../widgets/gradient_scaffold.dart';
import 'summary_screen.dart';
import '../services/local_storage_service.dart';
import 'folder_detail_screen.dart';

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
    // Show summary screen. If we haven't generated a summary yet, we do it now.
    // Since we are in chat, we can ask the chat model to summarize.

    // Check if we already have a generated summary for this session?
    // It's cleaner to re-generate or ask context.

    // Let's ask the chat session for a summary to keep context.
    // Or call summarizeFile separately? calling summarizeFile is safer for "Standard" summary format.
    // But we don't have the file bytes here readily available unless we passed them.
    // We passed ChatSession.

    // Solution: Ask ChatSession for a summary.
    setState(() => _isTyping = true);

    if (widget.chatSession == null) {
      setState(() => _isTyping = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot generate summary in read-only mode'),
          ),
        );
      }
      return;
    }

    try {
      final response = await widget.chatSession!.sendMessage(
        Content.text("Please provide a comprehensive summary of the document."),
      );
      if (response.text != null && mounted) {
        setState(() => _isTyping = false); // Stop typing loader

        // Save this summary if we have an ID
        if (widget.summaryId != null) {
          await _storageService.updateSummaryText(
            widget.summaryId!,
            response.text!,
          );
        }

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

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chat',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.fileName,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textPrimary.withValues(alpha: 0.7),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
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
                Icons.summarize_outlined,
                color: AppTheme.accentCyan,
              ),
              tooltip: 'View Summary',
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
