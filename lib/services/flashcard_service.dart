import '../models/flashcard_model.dart';

class FlashcardService {
  Future<List<FlashcardModel>> generateFlashcards(String summaryText) async {
    // Simulate processing delay
    await Future.delayed(const Duration(seconds: 1));

    // Simple rule-based generation (mock)
    // In a real app, this would use an AI API
    final List<FlashcardModel> flashcards = [];
    final sentences = summaryText.split(RegExp(r'(?<=[.?!])\s+'));

    for (var i = 0; i < sentences.length && i < 5; i++) {
      if (sentences[i].length > 20) {
        flashcards.add(
          FlashcardModel(
            question: 'What is the key point of sentence ${i + 1}?',
            answer: sentences[i],
          ),
        );
      }
    }

    if (flashcards.isEmpty) {
      flashcards.add(
        FlashcardModel(
          question: 'What is this summary about?',
          answer: 'This is a summary of the uploaded document.',
        ),
      );
    }

    return flashcards;
  }
}
