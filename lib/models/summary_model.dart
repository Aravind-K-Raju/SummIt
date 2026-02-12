import 'dart:convert';

enum SummaryType { short, detailed, bulletPoints, examOriented, keyConcepts }

class SummaryModel {
  final String id;
  final String fileName;
  final DateTime date;
  final String summaryText;
  final SummaryType type;
  final List<Map<String, dynamic>>? chatHistory;
  final String? filePath;

  SummaryModel({
    required this.id,
    required this.fileName,
    required this.date,
    required this.summaryText,
    required this.type,
    this.chatHistory,
    this.filePath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'date': date.toIso8601String(),
      'summaryText': summaryText,
      'type': type.index,
      'chatHistory': chatHistory,
      'filePath': filePath,
    };
  }

  factory SummaryModel.fromMap(Map<String, dynamic> map) {
    return SummaryModel(
      id: map['id'],
      fileName: map['fileName'],
      date: DateTime.parse(map['date']),
      summaryText: map['summaryText'],
      type: SummaryType.values[map['type']],
      chatHistory: map['chatHistory'] != null
          ? List<Map<String, dynamic>>.from(map['chatHistory'])
          : null,
      filePath: map['filePath'],
    );
  }

  String toJson() => json.encode(toMap());

  factory SummaryModel.fromJson(String source) =>
      SummaryModel.fromMap(json.decode(source));
}
