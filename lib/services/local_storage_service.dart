import 'package:shared_preferences/shared_preferences.dart';
import '../models/summary_model.dart';

class LocalStorageService {
  static const String _summariesKey = 'saved_summaries';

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
}
