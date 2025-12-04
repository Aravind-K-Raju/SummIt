import 'dart:convert';

class FlashcardModel {
  final String question;
  final String answer;

  FlashcardModel({required this.question, required this.answer});

  Map<String, dynamic> toMap() {
    return {'question': question, 'answer': answer};
  }

  factory FlashcardModel.fromMap(Map<String, dynamic> map) {
    return FlashcardModel(question: map['question'], answer: map['answer']);
  }

  String toJson() => json.encode(toMap());

  factory FlashcardModel.fromJson(String source) =>
      FlashcardModel.fromMap(json.decode(source));
}
