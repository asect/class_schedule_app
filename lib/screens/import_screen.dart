import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/schedule_provider.dart';
import '../services/file_service.dart';
import '../models/course.dart';
import '../utils/course_colors.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  File? _selectedFile;
  List<Course>? _recognizedCourses;
  bool _isProcessing = false;
  String? _statusMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('导入课表'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '选择导入方式',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _ImportOptionCard(
              icon: Icons.camera_alt,
              title: '拍照识别',
              subtitle: '拍摄课表照片，自动识别课程信息',
              color: Colors.blue,
              onTap: _takePhoto,
            ),
            const SizedBox(height: 12),
            _ImportOptionCard(
              icon: Icons.photo_library,
              title: '从相册选择图片',
              subtitle: '选择已有的课表截图',
              color: Colors.green,
              onTap: _pickImage,
            ),
            const SizedBox(height: 12),
            _ImportOptionCard(
              icon: Icons.file_present,
              title: '选择文件',
              subtitle: '支持 Excel (.xlsx/.xls) 和 PDF 文件',
              color: Colors.orange,
              onTap: _pickFile,
            ),
            const SizedBox(height: 24),
            if (_selectedFile != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.insert_drive_file, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedFile!.path.split('/').last,
                        style: theme.textTheme.bodyMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() {
                        _selectedFile = null;
                        _recognizedCourses = null;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isProcessing ? null : _processFile,
                icon: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.auto_fix_high),
                label: Text(_isProcessing ? '正在识别...' : '开始识别'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _statusMessage!.contains('成功')
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _statusMessage!.contains('成功')
                        ? Colors.green.withValues(alpha: 0.3)
                        : Colors.red.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _statusMessage!.contains('成功')
                          ? Icons.check_circle
                          : Icons.error,
                      color: _statusMessage!.contains('成功')
                          ? Colors.green
                          : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_statusMessage!)),
                  ],
                ),
              ),
            ],
            if (_recognizedCourses != null && _recognizedCourses!.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '识别结果 (${_recognizedCourses!.length} 门)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _saveCourses,
                    icon: const Icon(Icons.save),
                    label: const Text('保存到课表'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...(_recognizedCourses!.map((course) => _CoursePreviewCard(
                    course: course,
                    onEdit: () {},
                    onDelete: () => _removeCourse(course),
                  ))),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _takePhoto() async {
    final file = await FileService().takePhoto();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _recognizedCourses = null;
        _statusMessage = null;
      });
    }
  }

  Future<void> _pickImage() async {
    final file = await FileService().pickImage();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _recognizedCourses = null;
        _statusMessage = null;
      });
    }
  }

  Future<void> _pickFile() async {
    final file = await FileService().pickFile();
    if (file != null) {
      setState(() {
        _selectedFile = file;
        _recognizedCourses = null;
        _statusMessage = null;
      });
    }
  }

  Future<void> _processFile() async {
    if (_selectedFile == null) return;

    setState(() {
      _isProcessing = true;
      _statusMessage = null;
    });

    final provider = context.read<ScheduleProvider>();
    final fileType = FileService.getFileType(_selectedFile!);

    ImportResult result;
    switch (fileType) {
      case SupportedFileType.image:
        result = await provider.importFromImage(_selectedFile!);
        break;
      case SupportedFileType.excel:
        result = await provider.importFromExcel(_selectedFile!);
        break;
      default:
        result = ImportResult(
          success: false,
          message: '不支持的文件格式，请选择图片或 Excel 文件',
        );
    }

    setState(() {
      _isProcessing = false;
      _statusMessage = result.message;
      if (result.success && result.courses != null) {
        _recognizedCourses = result.courses;
      }
    });
  }

  void _saveCourses() {
    if (_recognizedCourses == null) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已保存 ${_recognizedCourses!.length} 门课程'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _removeCourse(Course course) {
    setState(() {
      _recognizedCourses?.remove(course);
    });
  }
}

class _ImportOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ImportOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.2)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.6),
                            fontSize: 13)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoursePreviewCard extends StatelessWidget {
  final Course course;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _CoursePreviewCard({required this.course, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final colorHex = course.colorHex ?? CourseColors.autoColor(course.dayOfWeek);
    final color = CourseColors.hexToColor(colorHex);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        leading: Container(
          width: 4,
          height: 40,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        title: Text(course.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${course.dayOfWeekText} ${course.periodText}  ${course.classroom}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, size: 18),
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete, size: 18, color: Colors.red),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
