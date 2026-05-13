import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/course.dart';
import '../models/schedule_settings.dart';

/// 数据持久化服务
class StorageService {
  static const String _courseBoxName = 'courses';
  static const String _settingsBoxName = 'settings';
  static const String _settingsKey = 'schedule_settings';

  late Box<Course> _courseBox;
  late Box _settingsBox;

  /// 初始化 Hive
  Future<void> init() async {
    await Hive.initFlutter();

    // 注册适配器
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(CourseAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ScheduleSettingsAdapter());
    }

    _courseBox = await Hive.openBox<Course>(_courseBoxName);
    _settingsBox = await Hive.openBox(_settingsBoxName);
  }

  /// 获取所有课程
  List<Course> getAllCourses() {
    return _courseBox.values.toList();
  }

  /// 按星期获取课程
  List<Course> getCoursesByDay(int dayOfWeek) {
    return _courseBox.values
        .where((c) => c.dayOfWeek == dayOfWeek)
        .toList()
      ..sort((a, b) => a.startPeriod.compareTo(b.startPeriod));
  }

  /// 按周次获取课程
  List<Course> getCoursesByWeek(int week) {
    return _courseBox.values
        .where((c) => c.weeks.contains(week))
        .toList()
      ..sort((a, b) {
        if (a.dayOfWeek != b.dayOfWeek) return a.dayOfWeek.compareTo(b.dayOfWeek);
        return a.startPeriod.compareTo(b.startPeriod);
      });
  }

  /// 保存单个课程
  Future<void> saveCourse(Course course) async {
    await _courseBox.put(course.id, course);
  }

  /// 批量保存课程
  Future<void> saveCourses(List<Course> courses) async {
    final map = {for (var c in courses) c.id: c};
    await _courseBox.putAll(map);
  }

  /// 删除课程
  Future<void> deleteCourse(String id) async {
    await _courseBox.delete(id);
  }

  /// 清空所有课程
  Future<void> clearAllCourses() async {
    await _courseBox.clear();
  }

  /// 获取设置
  ScheduleSettings getSettings() {
    final json = _settingsBox.get(_settingsKey);
    if (json == null) return ScheduleSettings();
    return ScheduleSettings.fromJson(
        Map<String, dynamic>.from(jsonDecode(json as String)));
  }

  /// 保存设置
  Future<void> saveSettings(ScheduleSettings settings) async {
    await _settingsBox.put(_settingsKey, jsonEncode(settings.toJson()));
  }

  /// 关闭
  Future<void> close() async {
    await _courseBox.close();
    await _settingsBox.close();
  }
}
