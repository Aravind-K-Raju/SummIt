class FolderModel {
  final String id;
  final String name;
  final DateTime dateCreated;
  final List<String> summaryIds;
  final List<Map<String, dynamic>>? chatHistory;
  final List<String>? savedSummaryIds;

  FolderModel({
    required this.id,
    required this.name,
    required this.dateCreated,
    required this.summaryIds,
    this.chatHistory,
    this.savedSummaryIds,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'dateCreated': dateCreated.toIso8601String(),
      'summaryIds': summaryIds,
      'chatHistory': chatHistory,
      'savedSummaryIds': savedSummaryIds,
    };
  }

  factory FolderModel.fromJson(Map<String, dynamic> json) {
    return FolderModel(
      id: json['id'],
      name: json['name'],
      dateCreated: DateTime.parse(json['dateCreated']),
      summaryIds: List<String>.from(json['summaryIds'] ?? []),
      chatHistory: json['chatHistory'] != null
          ? List<Map<String, dynamic>>.from(json['chatHistory'])
          : null,
      savedSummaryIds: json['savedSummaryIds'] != null
          ? List<String>.from(json['savedSummaryIds'])
          : [],
    );
  }
}
