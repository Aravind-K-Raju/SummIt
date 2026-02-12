import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/summary_model.dart';
import '../models/folder_model.dart';

class LocalStorageService {
  static const String _summariesKey = 'saved_summaries';
  static const String _foldersKey = 'saved_folders';

  // --- Summaries ---

  Future<void> saveSummary(SummaryModel summary) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> summaries = prefs.getStringList(_summariesKey) ?? [];
    summaries.add(summary.toJson());
    await prefs.setStringList(_summariesKey, summaries);
  }

  Future<List<SummaryModel>> getSummaries() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> summaries = prefs.getStringList(_summariesKey) ?? [];
    return summaries.map((e) => SummaryModel.fromJson(e)).toList();
  }

  Future<void> deleteSummary(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> summaries = prefs.getStringList(_summariesKey) ?? [];
    summaries.removeWhere((e) => SummaryModel.fromJson(e).id == id);
    await prefs.setStringList(_summariesKey, summaries);
  }

  // --- Folders ---

  Future<FolderModel> createFolder(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> folders = prefs.getStringList(_foldersKey) ?? [];
    final newFolder = FolderModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      dateCreated: DateTime.now(),
      summaryIds: [],
    );
    folders.add(jsonEncode(newFolder.toJson()));
    await prefs.setStringList(_foldersKey, folders);
    return newFolder;
  }

  Future<List<FolderModel>> getFolders() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> folders = prefs.getStringList(_foldersKey) ?? [];
    return folders.map((e) => FolderModel.fromJson(jsonDecode(e))).toList();
  }

  Future<void> deleteFolder(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> folders = prefs.getStringList(_foldersKey) ?? [];
    folders.removeWhere((e) => FolderModel.fromJson(jsonDecode(e)).id == id);
    await prefs.setStringList(_foldersKey, folders);
  }

  Future<void> addSummaryToFolder(String folderId, String summaryId) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> folderJsonList = prefs.getStringList(_foldersKey) ?? [];

    // Find and update folder
    final updatedFolderList = folderJsonList.map((folderStr) {
      final folder = FolderModel.fromJson(jsonDecode(folderStr));
      if (folder.id == folderId) {
        final updatedIds = List<String>.from(folder.summaryIds)..add(summaryId);
        final updatedFolder = FolderModel(
          id: folder.id,
          name: folder.name,
          dateCreated: folder.dateCreated,
          summaryIds: updatedIds,
          chatHistory: folder.chatHistory, // Preserve history
        );
        return jsonEncode(updatedFolder.toJson());
      }
      return folderStr;
    }).toList();

    await prefs.setStringList(_foldersKey, updatedFolderList);
  }

  Future<void> addSavedSummaryToFolder(
    String folderId,
    String summaryId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> folderJsonList = prefs.getStringList(_foldersKey) ?? [];

    // Find and update folder
    final updatedFolderList = folderJsonList.map((folderStr) {
      final folder = FolderModel.fromJson(jsonDecode(folderStr));
      if (folder.id == folderId) {
        final updatedSavedIds = List<String>.from(folder.savedSummaryIds ?? [])
          ..add(summaryId);
        final updatedFolder = FolderModel(
          id: folder.id,
          name: folder.name,
          dateCreated: folder.dateCreated,
          summaryIds: folder.summaryIds,
          chatHistory: folder.chatHistory,
          savedSummaryIds: updatedSavedIds,
        );
        return jsonEncode(updatedFolder.toJson());
      }
      return folderStr;
    }).toList();

    await prefs.setStringList(_foldersKey, updatedFolderList);
  }

  Future<void> updateChatHistory(
    String summaryId,
    List<Map<String, dynamic>> history,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> summaries = prefs.getStringList(_summariesKey) ?? [];

    final updatedSummaries = summaries.map((summaryJson) {
      final summaryMap = jsonDecode(summaryJson);
      if (summaryMap['id'] == summaryId) {
        summaryMap['chatHistory'] = history;
        return jsonEncode(summaryMap);
      }
      return summaryJson;
    }).toList();

    await prefs.setStringList(_summariesKey, updatedSummaries);
  }

  Future<void> updateSummaryText(String summaryId, String newText) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> summaries = prefs.getStringList(_summariesKey) ?? [];

    final updatedSummaries = summaries.map((summaryJson) {
      final summaryMap = jsonDecode(summaryJson);
      if (summaryMap['id'] == summaryId) {
        summaryMap['summaryText'] = newText;
        return jsonEncode(summaryMap);
      }
      return summaryJson;
    }).toList();

    await prefs.setStringList(_summariesKey, updatedSummaries);
  }

  Future<void> updateFolderChatHistory(
    String folderId,
    List<Map<String, dynamic>> history,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> folders = prefs.getStringList(_foldersKey) ?? [];

    final updatedFolders = folders.map((folderJson) {
      final folderMap = jsonDecode(folderJson);
      if (folderMap['id'] == folderId) {
        folderMap['chatHistory'] = history;
        return jsonEncode(folderMap);
      }
      return folderJson;
    }).toList();

    await prefs.setStringList(_foldersKey, updatedFolders);
  }

  Future<void> deleteFolderAndContents(String folderId) async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Get the folder to find its summaries
    final List<String> folders = prefs.getStringList(_foldersKey) ?? [];
    FolderModel? targetFolder;
    try {
      final folderJson = folders.firstWhere(
        (f) => FolderModel.fromJson(jsonDecode(f)).id == folderId,
      );
      targetFolder = FolderModel.fromJson(jsonDecode(folderJson));
    } catch (_) {
      // Folder not found
      return;
    }

    if (true) {
      // 2. Delete all associated summaries
      final allSummaryIds = [
        ...targetFolder.summaryIds,
        ...?targetFolder.savedSummaryIds,
      ];

      final List<String> summaries = prefs.getStringList(_summariesKey) ?? [];
      summaries.removeWhere((s) {
        final summary = SummaryModel.fromJson(s);
        return allSummaryIds.contains(summary.id);
      });
      await prefs.setStringList(_summariesKey, summaries);
    }

    // 3. Delete the folder itself
    folders.removeWhere(
      (f) => FolderModel.fromJson(jsonDecode(f)).id == folderId,
    );
    await prefs.setStringList(_foldersKey, folders);
  }
}
