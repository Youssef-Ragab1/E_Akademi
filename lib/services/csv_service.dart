import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/attendance_model.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// CSV Service
/// Handles importing students from CSV and exporting attendance reports.
/// ═══════════════════════════════════════════════════════════════════════

class CsvService {
  // ═══════════════════════════════════════════════════════════
  // IMPORT
  // ═══════════════════════════════════════════════════════════

  /// Import student data from a CSV file.
  ///
  /// Expected CSV format:
  /// ```
  /// student_id, name, email     (header row — optional)
  /// 20210001, أحمد محمد, ahmed@example.com
  /// 20210002, سارة علي, sara@example.com
  /// ```
  ///
  /// Returns a list of maps with keys: 'studentId', 'name', 'email'.
  /// At minimum, 'studentId' is required (first column).
  Future<List<Map<String, String>>> importStudentsFromCsv(
    File csvFile,
  ) async {
    try {
      // Read file content — try UTF-8 first, then latin1 as fallback
      String content;
      try {
        content = await csvFile.readAsString();
      } catch (_) {
        debugPrint('CsvService: UTF-8 read failed, trying latin1...');
        final bytes = await csvFile.readAsBytes();
        content = String.fromCharCodes(bytes);
      }

      // Strip BOM (Byte Order Mark) if present
      if (content.startsWith('\uFEFF')) {
        content = content.substring(1);
        debugPrint('CsvService: Stripped BOM');
      }

      // Normalize line endings: \r\n → \n, then \r → \n
      content = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
      content = content.trim();

      if (content.isEmpty) {
        throw Exception('csvEmpty');
      }

      debugPrint(
        'CsvService: File read OK '
        '(${content.length} chars, '
        '${content.split('\n').length} lines)',
      );

      // Try parsing with the csv package first
      List<List<dynamic>> rows;
      try {
        rows = const CsvToListConverter(
          shouldParseNumbers: false, // Keep IDs as strings
          eol: '\n',
        ).convert(content);
        debugPrint('CsvService: CsvToListConverter parsed ${rows.length} rows');
      } catch (e) {
        debugPrint('CsvService: CsvToListConverter failed ($e), '
            'using manual parser');
        rows = [];
      }

      // Fallback: manual line-by-line parsing if csv package fails
      if (rows.isEmpty || rows.length <= 1) {
        debugPrint('CsvService: Using manual CSV parser as fallback');
        rows = _manualParseCsv(content);
        debugPrint('CsvService: Manual parser found ${rows.length} rows');
      }

      if (rows.isEmpty) {
        throw Exception('csvEmpty');
      }

      final List<Map<String, String>> students = [];
      int startRow = 0;

      // Detect header row
      if (_isHeaderRow(rows[0])) {
        startRow = 1;
        debugPrint('CsvService: Header row detected, skipping first row');
      }

      for (int i = startRow; i < rows.length; i++) {
        final row = rows[i];
        if (row.isEmpty) continue;

        // First column: studentId (required)
        final String studentId = row[0].toString().trim();
        if (studentId.isEmpty) continue;

        // Second column: name (optional)
        final String name =
            row.length > 1 ? row[1].toString().trim() : '';

        // Third column: email (optional)
        final String email =
            row.length > 2 ? row[2].toString().trim() : '';

        students.add({
          'studentId': studentId,
          'name': name,
          'email': email,
        });
      }

      if (students.isEmpty) {
        throw Exception('noStudentDataFound');
      }

      debugPrint(
        'CsvService: Imported ${students.length} students from CSV',
      );
      return students;
    } catch (e) {
      debugPrint('CsvService: Import error - $e');
      rethrow;
    }
  }

  /// Manual CSV parser — splits by newline then by comma.
  /// Used as a fallback when the csv package fails.
  List<List<String>> _manualParseCsv(String content) {
    final List<List<String>> rows = [];
    final lines = content.split('\n');

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      // Split by comma (handles simple CSV without quoted fields)
      final fields = trimmed.split(',').map((f) => f.trim()).toList();
      rows.add(fields);
    }

    return rows;
  }

  /// Check if the first row is a header row.
  bool _isHeaderRow(List<dynamic> row) {
    if (row.isEmpty) return false;
    final first = row[0].toString().toLowerCase().trim();
    return first.contains('student') ||
        first.contains('id') ||
        first.contains('الرقم') ||
        first.contains('رقم') ||
        first.contains('number') ||
        first.contains('öğrenci') ||
        first.contains('numara');
  }

  // ═══════════════════════════════════════════════════════════
  // EXPORT
  // ═══════════════════════════════════════════════════════════

  /// Export attendance report as a CSV file.
  ///
  /// Generates a CSV with columns:
  /// Student ID, Student Name, Status, Confidence, Date/Time
  ///
  /// Returns the file path of the generated CSV.
  Future<String> exportAttendanceCsv({
    required String courseId,
    required String courseName,
    required List<AttendanceModel> records,
  }) async {
    try {
      // Build CSV rows
      final List<List<dynamic>> csvData = [
        // Header row
        [
          'Student ID',
          'Student Name',
          'Status',
          'Match Rate',
          'Date & Time',
        ],
      ];

      // Data rows
      for (final record in records) {
        final statusLabel = _getStatusLabel(record.status);
        final dateStr =
            DateFormat('yyyy-MM-dd HH:mm').format(record.timestamp);

        csvData.add([
          record.studentId,
          record.studentName,
          statusLabel,
          record.confidencePercentage,
          dateStr,
        ]);
      }

      // Convert to CSV string
      final String csvString =
          const ListToCsvConverter().convert(csvData);

      // Save file
      final Directory dir = await getApplicationDocumentsDirectory();
      final String timestamp =
          DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final String fileName =
          'attendance_${courseName}_$timestamp.csv';
      final String filePath = '${dir.path}/$fileName';

      final File file = File(filePath);
      await file.writeAsString(csvString);

      debugPrint('CsvService: Attendance exported to $filePath');
      return filePath;
    } catch (e) {
      debugPrint('CsvService: Export error - $e');
      rethrow;
    }
  }

  /// Export a summary attendance report for a course.
  ///
  /// Generates a CSV with columns:
  /// Student ID, Student Name, Total Sessions, Present, Absent, Attendance %
  Future<String> exportAttendanceSummary({
    required String courseName,
    required int totalSessions,
    required Map<String, Map<String, dynamic>> studentSummary,
  }) async {
    try {
      final List<List<dynamic>> csvData = [
        // Header
        [
          'Student ID',
          'Student Name',
          'Total Sessions',
          'Present',
          'Absent',
          'Attendance %',
        ],
      ];

      // Data rows
      studentSummary.forEach((studentId, data) {
        final int presentCount = data['presentCount'] as int? ?? 0;
        final int absentCount = totalSessions - presentCount;
        final double percentage = totalSessions > 0
            ? (presentCount / totalSessions * 100)
            : 0.0;

        csvData.add([
          studentId,
          data['name'] ?? '',
          totalSessions,
          presentCount,
          absentCount,
          '${percentage.toStringAsFixed(1)}%',
        ]);
      });

      // Convert and save
      final String csvString =
          const ListToCsvConverter().convert(csvData);
      final Directory dir = await getApplicationDocumentsDirectory();
      final String timestamp =
          DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final String fileName =
          'summary_${courseName}_$timestamp.csv';
      final String filePath = '${dir.path}/$fileName';

      final File file = File(filePath);
      await file.writeAsString(csvString);

      debugPrint('CsvService: Summary exported to $filePath');
      return filePath;
    } catch (e) {
      debugPrint('CsvService: Export summary error - $e');
      rethrow;
    }
  }

  /// Get status label for export.
  String _getStatusLabel(String status) {
    switch (status) {
      case 'present':
        return 'Present';
      case 'failed_face':
        return 'Failed Verification';
      case 'pending':
        return 'Pending';
      default:
        return status;
    }
  }
}
