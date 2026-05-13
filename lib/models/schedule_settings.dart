import 'package:hive/hive.dart';

part 'schedule_settings.g.dart';

@HiveType(typeId: 1)
class ScheduleSettings extends HiveObject {
  @HiveField(0)
  int totalWeeks; // 总周数，如 16

  @HiveField(1)
  DateTime semesterStart; // 学期开始日期（第一周周一）

  @HiveField(2)
  int periodsPerDay; // 每天节数，如 12

  @HiveField(3)
  Map<int, String> periodTimes; // 节次对应时间，如 {1: "08:00", 2: "08:50", ...}

  @HiveField(4)
  String? calendarAccountName; // 日历账户名

  ScheduleSettings({
    this.totalWeeks = 16,
    DateTime? semesterStart,
    this.periodsPerDay = 12,
    Map<int, String>? periodTimes,
    this.calendarAccountName = '课表助手',
  })  : semesterStart = semesterStart ?? _defaultSemesterStart(),
        periodTimes = periodTimes ?? _defaultPeriodTimes();

  static DateTime _defaultSemesterStart() {
    // 默认当前周的周一
    final now = DateTime.now();
    return now.subtract(Duration(days: now.weekday - 1));
  }

  static Map<int, String> _defaultPeriodTimes() {
    return {
      1: '08:00',
      2: '08:50',
      3: '09:50',
      4: '10:40',
      5: '11:30',
      6: '13:30',
      7: '14:20',
      8: '15:10',
      9: '16:00',
      10: '16:50',
      11: '18:30',
      12: '19:20',
    };
  }

  /// 节次对应的时间段，如 "08:00-08:45"
  String getPeriodTimeRange(int period) {
    final start = periodTimes[period];
    if (start == null) return '';
    // 假设每节课 45 分钟
    final parts = start.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final endM = m + 45;
    final endH = h + endM ~/ 60;
    final endMinute = endM % 60;
    return '$start-${endH.toString().padLeft(2, '0')}:${endMinute.toString().padLeft(2, '0')}';
  }

  /// 根据周次和节次计算具体日期时间
  DateTime getDateTimeForSlot(int week, int dayOfWeek, int period) {
    // 第 week 周的 dayOfWeek（1=周一）
    final weekStart = semesterStart.add(Duration(days: (week - 1) * 7));
    final date = weekStart.add(Duration(days: dayOfWeek - 1));
    final timeStr = periodTimes[period] ?? '08:00';
    final parts = timeStr.split(':');
    return DateTime(
        date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1]));
  }

  Map<String, dynamic> toJson() => {
        'totalWeeks': totalWeeks,
        'semesterStart': semesterStart.toIso8601String(),
        'periodsPerDay': periodsPerDay,
        'periodTimes': periodTimes,
        'calendarAccountName': calendarAccountName,
      };

  factory ScheduleSettings.fromJson(Map<String, dynamic> json) =>
      ScheduleSettings(
        totalWeeks: json['totalWeeks'] as int? ?? 16,
        semesterStart: json['semesterStart'] != null
            ? DateTime.parse(json['semesterStart'] as String)
            : null,
        periodsPerDay: json['periodsPerDay'] as int? ?? 12,
        periodTimes: json['periodTimes'] != null
            ? Map<int, String>.from(json['periodTimes'] as Map)
            : null,
        calendarAccountName:
            json['calendarAccountName'] as String? ?? '课表助手',
      );
}
