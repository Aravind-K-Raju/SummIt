import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:read_pdf_text/read_pdf_text.dart';
import 'progress_http_client.dart';

import '../models/summary_model.dart';

class ApiService {
  // gemini-2.5-flash-lite is the current supported free-tier model (2026).
  static const String _modelName = 'gemini-2.5-flash-lite';

  Future<ChatSession> startChatSession(
    PlatformFile? file, {
    required SummaryType summaryType,
    void Function(int bytes, int totalBytes)? onProgress,
  }) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('GEMINI_API_KEY is not set in .env file');
    }

    // configure client
    final baseClient = http.Client();
    final client = onProgress != null
        ? ProgressHttpClient(baseClient, onProgress: onProgress)
        : baseClient;

    final model = GenerativeModel(
      model: _modelName,
      apiKey: apiKey,
      httpClient: client,
    );

    String textContent = '';

    if (file != null) {
      if (file.extension?.toLowerCase() == 'pdf' && file.path != null) {
        try {
          textContent = await ReadPdfText.getPDFtext(file.path!);
        } catch (e) {
          throw Exception('Failed to extract text from PDF: $e');
        }
      } else if (file.path != null) {
        // Fallback for text files
        textContent = await File(file.path!).readAsString();
      } else {
        throw Exception('Unable to read file content');
      }
    }

    String styleInstruction = '';
    switch (summaryType) {
      case SummaryType.short:
        styleInstruction = 'Keep answers concise and brief.';
        break;
      case SummaryType.detailed:
        styleInstruction = 'Provide detailed and comprehensive answers.';
        break;
      case SummaryType.bulletPoints:
        styleInstruction = 'Use bullet points to structure your answers.';
        break;
      case SummaryType.examOriented:
        styleInstruction =
            'Focus on key concepts and potential exam questions.';
        break;
      case SummaryType.keyConcepts:
        styleInstruction = 'Highlight core definitions and critical concepts.';
        break;
    }

    final history = [
      Content.multi([
        TextPart(
          textContent.isNotEmpty
              ? 'You are a helpful assistant. $styleInstruction Use the following document content as context to answer the user\'s questions. If the user asks for a summary, provide a key point summary following the requested style.\n\nDocument Content:\n$textContent'
              : 'You are a helpful assistant. Answer the user\'s questions to the best of your ability. $styleInstruction',
        ),
      ]),
    ];

    return model.startChat(
      history: history,
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
      ],
    );
  }

  Future<ChatSession> resumeChatSession(List<Content> history) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('GEMINI_API_KEY is not set in .env file');
    }

    final model = GenerativeModel(model: _modelName, apiKey: apiKey);

    return model.startChat(
      history: history,
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
      ],
    );
  }

  Future<String> summarizeFile(
    PlatformFile file, {
    void Function(int bytes, int totalBytes)? onProgress,
  }) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('GEMINI_API_KEY is not set in .env file');
    }

    // configure client
    final baseClient = http.Client();
    final client = onProgress != null
        ? ProgressHttpClient(baseClient, onProgress: onProgress)
        : baseClient;

    final model = GenerativeModel(
      model: _modelName,
      apiKey: apiKey,
      httpClient: client,
    );

    String textContent = '';

    if (file.extension?.toLowerCase() == 'pdf' && file.path != null) {
      try {
        textContent = await ReadPdfText.getPDFtext(file.path!);
      } catch (e) {
        throw Exception('Failed to extract text from PDF: $e');
      }
    } else if (file.path != null) {
      textContent = await File(file.path!).readAsString();
    } else {
      throw Exception('Unable to read file content');
    }

    final prompt =
        'Please summarize the following document key points, structure, and important details. Return the summary in markdown format.\n\nDocument Content:\n$textContent';

    try {
      final content = [Content.text(prompt)];

      final response = await model.generateContent(content);

      if (response.text == null) {
        throw Exception('Empty response from Gemini');
      }

      return response.text!;
    } catch (e) {
      throw Exception('Gemini API Error: $e');
    } finally {
      // Clean up client if we created a wrapped one, usually acceptable to just let GC handle it
      // or if baseClient needs closing. http.Client() usually should be closed.
      // But passing it to GenerativeModel might mean GM owns it? Docs don't say.
      // Safe to close here? The response is already received.
      client.close();
    }
  }
}
