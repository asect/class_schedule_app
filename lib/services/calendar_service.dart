import 'dart:ui';
import 'package:device_calendar/device_calendar.dart';
import '../models/course.dart';
import '../models/schedule_settings.dart';

/// 系统日历同步服务
class CalendarService {
  final DeviceCalendarPlugin _calendarPlugin = DeviceCalendarPlugin();

  /// 请求日历权限
  Future<bool> requestPermission() async {
    final result = await _calendarPlugin.requestPermissions();
    return result.isSuccess == true && result.data == true;
  }

  /// 获取或创建课表日历账户
  Future<String?> getOrCreateCalendar(String accountName) async {
    // 获取所有日历
    final calendarsResult = await _calendarPlugin.retrieveCalendars();
    if (calendarsResult.isSuccess != true) return null;

    // 查找已存在的课表日历
    for (final cal in calendarsResult.data ?? []) {
      if (cal.name == accountName) {
        return cal.id;
      }
    }

    // 创建新日历
    final createResult = await _calendarPlugin.createCalendar(
      accountName,
      calendarColor: const Color(0xFF4CAF50),
      localAccountName: accountName,
    );

    return (createResult.isSuccess == true) ? createResult.data : null;
  }

  /// 同步课程列表到系统日历
  Future<SyncResult> syncCoursesToCalendar(
    List<Course> courses,
    ScheduleSettings settings,
  ) async {
    // 检查权限
    final hasPermission = await requestPermission();
    if (!hasPermission) {
      return SyncResult(success: false, message: '没有日历权限');
    }

    // 获取或创建日历
    final calendarId =
        await getOrCreateCalendar(settings.calendarAccountName ?? '课表助手');
    if (calendarId == null) {
      return SyncResult(success: false, message: '无法创建日历');
    }

    int successCount = 0;
    int failCount = 0;

    for (final course in courses) {
      for (final week in course.weeks) {
        try {
          final event = _createEventForCourse(course, week, settings, calendarId);
          final result = await _calendarPlugin.createOrUpdateEvent(event);
          if (result?.isSuccess == true) {
            successCount++;
          } else {
            failCount++;
          }
        } catch (e) {
          failCount++;
        }
      }
    }

    return SyncResult(
      success: true,
      message: '同步完成：成功 $successCount 条，失败 $failCount 条',
      successCount: successCount,
      failCount: failCount,
    );
  }

  /// 为课程创建日历事件
  Event _createEventForCourse(
    Course course,
    int week,
    ScheduleSettings settings,
    String calendarId,
  ) {
    // 计算开始时间
    final startDateTime =
        settings.getDateTimeForSlot(week, course.dayOfWeek, course.startPeriod);
    final startTimeParts =
        (settings.periodTimes[course.startPeriod] ?? '08:00').split(':');

    // 计算结束时间
    final endTimeStr = settings.periodTimes[course.endPeriod] ?? '08:50';
    final endTimeParts = endTimeStr.split(':');
    // 结束时间 = 结束节次开始时间 + 45分钟
    final endHour = int.parse(endTimeParts[0]);
    final endMinute = int.parse(endTimeParts[1]) + 45;
    final endDateTime = DateTime(
      startDateTime.year,
      startDateTime.month,
      startDateTime.day,
      endHour + endMinute ~/ 60,
      endMinute % 60,
    );

    // 调整开始时间
    final adjustedStart = DateTime(
      startDateTime.year,
      startDateTime.month,
      startDateTime.day,
      int.parse(startTimeParts[0]),
      int.parse(startTimeParts[1]),
    );

    final event = Event(
      calendarId,
      title: course.name,
      description: _buildDescription(course, week),
      start: TZDateTime.from(adjustedStart, local),
      end: TZDateTime.from(endDateTime, local),
      location: course.classroom,
    );

    // 设置提醒（提前15分钟）
    event.reminders = [Reminder(minutes: 15)];

    return event;
  }

  String _buildDescription(Course course, int week) {
    final parts = <String>[
      '课程：${course.name}',
      if (course.teacher.isNotEmpty) '教师：${course.teacher}',
      '教室：${course.classroom}',
      '时间：${course.dayOfWeekText} ${course.periodText}',
      '第 $week 周',
    ];
    return parts.join('\n');
  }

  /// 删除课表日历中的所有事件
  Future<bool> clearCalendarEvents(String accountName) async {
    final calendarsResult = await _calendarPlugin.retrieveCalendars();
    if (calendarsResult.isSuccess != true) return false;

    for (final cal in calendarsResult.data ?? []) {
      if (cal.name == accountName && cal.id != null) {
        final eventsResult = await _calendarPlugin.retrieveEvents(
          cal.id!,
          RetrieveEventsParams(
            startDate: DateTime.now().subtract(const Duration(days: 365)),
            endDate: DateTime.now().add(const Duration(days: 365)),
          ),
        );
        if (eventsResult.isSuccess == true) {
          for (final event in eventsResult.data ?? []) {
            if (event.eventId != null) {
              await _calendarPlugin.deleteEvent(cal.id!, event.eventId!);
            }
          }
        }
      }
    }
    return true;
  }
}

/// 同步结果
class SyncResult {
  final bool success;
  final String message;
  final int successCount;
  final int failCount;

  SyncResult({
    required this.success,
    required this.message,
    this.successCount = 0,
    this.failCount = 0,
  });
}
