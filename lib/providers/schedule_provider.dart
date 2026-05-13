import 'dart:io';
import 'package:flutter/material.dart';
import '../models/course.dart';
import '../models/schedule_settings.dart';
import '../services/ocr_service.dart';
import '../services/excel_service.dart';
import '../services/calendar_service.dart';
import '../services/storage_service.dart';

/// 课表状态管理
class ScheduleProvider extends ChangeNotifier {
  final StorageService _storage = StorageService();
  final OcrService _ocrService = OcrService();
  final ExcelService _excelService = ExcelService();
  final CalendarService _calendarService = CalendarService();

  List<Course> _courses = [];
  ScheduleSettings _settings = ScheduleSettings();
  bool _isLoading = false;
  String? _errorMessage;
  int _currentWeek = 1;

  List<Course> get courses => _courses;
  ScheduleSettings get settings => _settings;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get currentWeek => _currentWeek;

  /// 初始化
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _storage.init();
      _courses = _storage.getAllCourses();
      _settings = _storage.getSettings();
      _currentWeek = _calculateCurrentWeek();
    } catch (e) {
      _errorMessage = '初始化失败: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 计算当前是第几周
  int _calculateCurrentWeek() {
    final now = DateTime.now();
    final diff = now.difference(_settings.semesterStart).inDays;
    if (diff < 0) return 1;
    return (diff / 7).floor() + 1;
  }

  /// 按星期获取当天课程
  List<Course> getCoursesForDay(int dayOfWeek, {int? week}) {
    final w = week ?? _currentWeek;
    return _courses
        .where((c) => c.dayOfWeek == dayOfWeek && c.weeks.contains(w))
        .toList()
      ..sort((a, b) => a.startPeriod.compareTo(b.startPeriod));
  }

  /// 获取当前周的所有课程
  List<Course> getCurrentWeekCourses() {
    return _courses
        .where((c) => c.weeks.contains(_currentWeek))
        .toList()
      ..sort((a, b) {
        if (a.dayOfWeek != b.dayOfWeek) return a.dayOfWeek.compareTo(b.dayOfWeek);
        return a.startPeriod.compareTo(b.startPeriod);
      });
  }

  /// 从图片导入课表
  Future<ImportResult> importFromImage(File imageFile) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final courses = await _ocrService.recognizeScheduleFromImage(imageFile);
      if (courses.isEmpty) {
        _errorMessage = '未能识别出课程信息，请尝试更清晰的图片';
        return ImportResult(success: false, message: _errorMessage!);
      }

      await _storage.saveCourses(courses);
      _courses = _storage.getAllCourses();
      return ImportResult(
        success: true,
        message: '成功识别 ${courses.length} 门课程',
        courses: courses,
      );
    } catch (e) {
      _errorMessage = '识别失败: $e';
      return ImportResult(success: false, message: _errorMessage!);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 从 Excel 文件导入课表
  Future<ImportResult> importFromExcel(File excelFile) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final courses = await _excelService.parseExcelFile(excelFile);
      if (courses.isEmpty) {
        _errorMessage = '未能解析出课程信息';
        return ImportResult(success: false, message: _errorMessage!);
      }

      await _storage.saveCourses(courses);
      _courses = _storage.getAllCourses();
      return ImportResult(
        success: true,
        message: '成功导入 ${courses.length} 门课程',
        courses: courses,
      );
    } catch (e) {
      _errorMessage = '解析失败: $e';
      return ImportResult(success: false, message: _errorMessage!);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 添加课程
  Future<void> addCourse(Course course) async {
    await _storage.saveCourse(course);
    _courses = _storage.getAllCourses();
    notifyListeners();
  }

  /// 更新课程
  Future<void> updateCourse(Course course) async {
    await _storage.saveCourse(course);
    _courses = _storage.getAllCourses();
    notifyListeners();
  }

  /// 删除课程
  Future<void> deleteCourse(String id) async {
    await _storage.deleteCourse(id);
    _courses = _storage.getAllCourses();
    notifyListeners();
  }

  /// 清空所有课程
  Future<void> clearAll() async {
    await _storage.clearAllCourses();
    _courses = [];
    notifyListeners();
  }

  /// 更新设置
  Future<void> updateSettings(ScheduleSettings settings) async {
    _settings = settings;
    await _storage.saveSettings(settings);
    _currentWeek = _calculateCurrentWeek();
    notifyListeners();
  }

  /// 同步到系统日历
  Future<SyncResult> syncToCalendar() async {
    _isLoading = true;
    notifyListeners();

    try {
      final result =
          await _calendarService.syncCoursesToCalendar(_courses, _settings);
      return result;
    } catch (e) {
      return SyncResult(success: false, message: '同步失败: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 设置当前周次
  void setCurrentWeek(int week) {
    _currentWeek = week;
    notifyListeners();
  }

  /// 设置颜色
  Future<void> setCourseColor(String courseId, String colorHex) async {
    final course = _courses.firstWhere((c) => c.id == courseId);
    final updated = course.copyWith(colorHex: colorHex);
    await _storage.saveCourse(updated);
    _courses = _storage.getAllCourses();
    notifyListeners();
  }

  @override
  void dispose() {
    _ocrService.dispose();
    _storage.close();
    super.dispose();
  }
}

/// 导入结果
class ImportResult {
  final bool success;
  final String message;
  final List<Course>? courses;

  ImportResult({required this.success, required this.message, this.courses});
}
