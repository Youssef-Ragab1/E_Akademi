import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../providers/course_provider.dart';
import '../../providers/locale_provider.dart';
import '../../services/csv_service.dart';
import '../../widgets/custom_button.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Import CSV Screen
/// Import students from a CSV file with preview and confirmation.
/// ═══════════════════════════════════════════════════════════════════════

class ImportCsvScreen extends StatefulWidget {
  final String courseId;
  final String courseName;

  const ImportCsvScreen({
    super.key,
    required this.courseId,
    required this.courseName,
  });

  @override
  State<ImportCsvScreen> createState() => _ImportCsvScreenState();
}

class _ImportCsvScreenState extends State<ImportCsvScreen> {
  final CsvService _csvService = CsvService();

  File? _selectedFile;
  String? _fileName;
  List<Map<String, String>> _parsedStudents = [];
  bool _isParsing = false;
  bool _isImporting = false;
  String? _parseError;

  Future<void> _pickCsvFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) return;

      final file = File(result.files.single.path!);
      setState(() {
        _selectedFile = file;
        _fileName = result.files.single.name;
        _parsedStudents = [];
        _parseError = null;
      });

      await _parseFile(file);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _parseError = context.tr('filePickFailed').replaceAll('{error}', '$e');
      });
    }
  }

  Future<void> _parseFile(File file) async {
    setState(() {
      _isParsing = true;
      _parseError = null;
    });

    try {
      final students = await _csvService.importStudentsFromCsv(file);
      setState(() {
        _parsedStudents = students;
        _isParsing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        final errorKey = e.toString().replaceFirst('Exception: ', '');
        _parseError = context.tr(errorKey);
        _isParsing = false;
      });
    }
  }

  Future<void> _handleImport() async {
    if (_selectedFile == null || _parsedStudents.isEmpty) return;

    setState(() => _isImporting = true);

    final courseProvider =
        Provider.of<CourseProvider>(context, listen: false);
    final count = await courseProvider.importStudentsFromCsv(
      widget.courseId,
      _selectedFile!,
    );

    if (!mounted) return;
    setState(() => _isImporting = false);

    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.success),
              const SizedBox(width: 12),
              Text(
                context.tr('importSuccess').replaceAll('{count}', '$count'),
                style: const TextStyle(color: AppColors.textPrimary),
              ),
            ],
          ),
          backgroundColor: AppColors.card,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
            side: const BorderSide(color: AppColors.success, width: 1),
          ),
          margin: const EdgeInsets.all(AppConstants.paddingMd),
        ),
      );
      Navigator.of(context).pop(true); // Return success
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: AppColors.error),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  courseProvider.error ?? context.tr('importFailed'),
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.card,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
            side: const BorderSide(color: AppColors.error, width: 1),
          ),
          margin: const EdgeInsets.all(AppConstants.paddingMd),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to locale changes for rebuild
    context.watch<LocaleProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMd,
              ),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
        ),
        title: Text(context.tr('importStudents')),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.paddingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Course info
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusMd,
                ),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.courseName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Instructions
            _buildInstructions(context),
            const SizedBox(height: 24),

            // File picker button
            CustomButton(
              text: _selectedFile == null
                  ? context.tr('selectCsvFile')
                  : context.tr('selectAnotherFile'),
              icon: Icons.file_upload_outlined,
              onPressed: _pickCsvFile,
              gradient: _selectedFile == null
                  ? null
                  : LinearGradient(
                      colors: [
                        AppColors.surface,
                        AppColors.surface,
                      ],
                    ),
              textColor: _selectedFile == null ? null : AppColors.primary,
            ),

            // Selected file info
            if (_fileName != null) ...[
              const SizedBox(height: 16),
              _buildFileInfo(context),
            ],

            // Parse error
            if (_parseError != null) ...[
              const SizedBox(height: 16),
              _buildError(context),
            ],

            // Parsing indicator
            if (_isParsing) ...[
              const SizedBox(height: 24),
              const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ],

            // Preview table
            if (_parsedStudents.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildPreview(context),
              const SizedBox(height: 24),
              CustomButton(
                text: context.tr('importStudentsCount').replaceAll('{count}', '${_parsedStudents.length}'),
                icon: Icons.download_rounded,
                isLoading: _isImporting,
                onPressed: _handleImport,
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                context.tr('csvFileFormat'),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('csvFormatDescription'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusSm,
              ),
            ),
            child: Text(
              context.tr('csvExampleData'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontFamily: 'monospace',
                    height: 1.6,
                  ),
              textDirection: TextDirection.ltr,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileInfo(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusSm,
              ),
            ),
            child: const Icon(
              Icons.description_rounded,
              color: AppColors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _fileName!,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (_parsedStudents.isNotEmpty)
                  Text(
                    context.tr('foundStudents').replaceAll('{count}', '${_parsedStudents.length}'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.success,
                        ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _selectedFile = null;
                _fileName = null;
                _parsedStudents = [];
                _parseError = null;
              });
            },
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _parseError!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.error,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('dataPreview'),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
            child: Column(
              children: [
                // Header row
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingMd,
                    vertical: 10,
                  ),
                  color: AppColors.primary.withValues(alpha: 0.1),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 32,
                        child: Text(
                          '#',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          context.tr('universityId'),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          context.tr('name'),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Data rows (show max 10)
                ...List.generate(
                  _parsedStudents.length > 10
                      ? 10
                      : _parsedStudents.length,
                  (index) {
                    final student = _parsedStudents[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppConstants.paddingMd,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.border.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 32,
                            child: Text(
                              '${index + 1}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.textMuted),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              student['studentId'] ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              student['name'] ?? '-',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // More indicator
                if (_parsedStudents.length > 10)
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      context.tr('andMoreStudents').replaceAll('{count}', '${_parsedStudents.length - 10}'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                            fontStyle: FontStyle.italic,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
