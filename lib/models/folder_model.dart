class FolderModel {
  final String id;
  final String name;
  final DateTime dateCreated;
  final List<String> summaryIds;

  FolderModel({
    required this.id,
    required this.name,
    required this.dateCreated,
    required this.summaryIds,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'dateCreated': dateCreated.toIso8601String(),
      'summaryIds': summaryIds,
    };
  }

  factory FolderModel.fromJson(Map<String, dynamic> json) {
    return FolderModel(
      id: json['id'],
      name: json['name'],
      dateCreated: DateTime.parse(json['dateCreated']),
      summaryIds: List<String>.from(json['summaryIds'] ?? []),
    );
  }
}
