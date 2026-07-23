import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../constants/api_constants.dart';
import '../models/api_response.dart';
import '../services/api_service.dart';
import '../services/secure_storage_service.dart';

enum ReportFormat { pdf, csv, excel }

class ReportsRepository {
  Future<String> downloadReport(ReportFormat format) async {
    final path = switch (format) {
      ReportFormat.pdf => ApiConstants.reportsPdf,
      ReportFormat.csv => ApiConstants.reportsCsv,
      ReportFormat.excel => ApiConstants.reportsExcel,
    };
    final extension = switch (format) {
      ReportFormat.pdf => 'pdf',
      ReportFormat.csv => 'csv',
      ReportFormat.excel => 'xlsx',
    };

    final token = await SecureStorageService.instance.getAccessToken();
    final uri = Uri.parse('${ApiService.instance.baseUrl}$path');
    final response = await http.get(uri, headers: {if (token != null) 'Authorization': 'Bearer $token'});

    if (response.statusCode != 200) {
      throw ApiException('Failed to generate report (HTTP ${response.statusCode})');
    }

    final docs = await getApplicationDocumentsDirectory();
    final reportsDir = Directory(p.join(docs.path, 'MonkeyDetection', 'Reports'));
    if (!await reportsDir.exists()) await reportsDir.create(recursive: true);

    final filename = 'monkey_detection_report_${DateTime.now().millisecondsSinceEpoch}.$extension';
    final file = File(p.join(reportsDir.path, filename));
    await file.writeAsBytes(response.bodyBytes, flush: true);
    return file.path;
  }
}
