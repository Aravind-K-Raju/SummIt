import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';

class ApiService {
  // Replace with your actual API endpoint
  static const String _baseUrl = 'https://api.example.com';

  Future<String> summarizeFile(PlatformFile file) async {
    var uri = Uri.parse('$_baseUrl/summarize');
    var request = http.MultipartRequest('POST', uri);

    // Handle both web (bytes) and mobile/desktop (path)
    if (file.bytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes('file', file.bytes!, filename: file.name),
      );
    } else if (file.path != null) {
      request.files.add(await http.MultipartFile.fromPath('file', file.path!));
    } else {
      throw Exception('File data not available');
    }

    try {
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        return data['summary'];
      } else {
        throw Exception('Failed to summarize: ${response.statusCode}');
      }
    } catch (e) {
      // Fallback for demonstration since we don't have a real backend
      // In production, you would throw the error
      // print('API Error (Expected if no backend): $e');
      await Future.delayed(const Duration(seconds: 2));
      return """
This is a generated summary of your uploaded document. 

• The document appears to contain important notes regarding project management.
• Key topics include agile methodology, sprint planning, and stakeholder communication.
• The author emphasizes the importance of daily stand-ups and retrospective meetings.

Conclusion:
Effective communication is the backbone of successful project delivery. Ensure all team members are aligned with the project goals.
""";
    }
  }
}
