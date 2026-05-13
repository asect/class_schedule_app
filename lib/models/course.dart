import 'package:hive/hive.dart';

part 'course.g.dart';

@HiveType(typeId: 0)
class Course extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String name; // 课程名

  @HiveField(2)
  String classroom; // 教室

  @HiveField(3)
  String teacher; // 教师

  @HiveField(4)
  int dayOfWeek; // 星期几 1-7

  @HiveField(5)
  int startPeriod; // 开始节次

  @HiveField(6)
  int endPeriod; // 结束节次

  @HiveField(7)
  List<int> weeks; // 周次列表，如 [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16]

  @HiveField(8)
  String? colorHex; // 显示颜色

  Course({
    required this.id,
    required this.name,
    this.classroom = '',
    this.teacher = '',
    required this.dayOfWeek,
    required this.startPeriod,
    required this.endPeriod,
    required this.weeks,
    this.colorHex,
  });

  /// 节次显示文本，如 "第1-2节"
  String get periodText {
    if (startPeriod == endPeriod) return '第$startPeriod节';
    return '第$startPeriod-$endPeriod节';
  }

  /// 周次显示文本，如 "1-16周"
  String get weekText {
    if (weeks.isEmpty) return '';
    // 尝试压缩显示
    _compressWeeks();
    return '${weeks.join(",")}周';
  }

  String _compressWeeks() {
    if (weeks.isEmpty) return '';
    final sorted = List<int>.from(weeks)..sort();
    final parts = <String>[];
    int start = sorted[0];
    int end = sorted[0];
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i] == end + 1) {
        end = sorted[i];
      } else {
        parts.add(start == end ? '$start' : '$start-$end');
        start = sorted[i];
        end = sorted[i];
      }
    }
    parts.add(start == end ? '$start' : '$start-$end');
    return parts.join(',');
  }

  /// 周次压缩显示
  String get weekTextCompressed {
    if (weeks.isEmpty) return '';
    final sorted = List<int>.from(weeks)..sort();
    final parts = <String>[];
    int start = sorted[0];
    int end = sorted[0];
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i] == end + 1) {
        end = sorted[i];
      } else {
        parts.add(start == end ? '$start' : '$start-$end');
        start = sorted[i];
        end = sorted[i];
      }
    }
    parts.add(start == end ? '$start' : '$start-$end');
    return '${parts.join(",")}周';
  }

  /// 星期几文字
  String get dayOfWeekText {
    const days = ['', '周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    if (dayOfWeek >= 1 && dayOfWeek <= 7) return days[dayOfWeek];
    return '周$dayOfWeek';
  }

  Course copyWith({
    String? name,
    String? classroom,
    String? teacher,
    int? dayOfWeek,
    int? startPeriod,
    int? endPeriod,
    List<int>? weeks,
    String? colorHex,
  }) {
    return Course(
      id: id,
      name: name ?? this.name,
      classroom: classroom ?? this.classroom,
      teacher: teacher ?? this.teacher,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      startPeriod: startPeriod ?? this.startPeriod,
      endPeriod: endPeriod ?? this.endPeriod,
      weeks: weeks ?? this.weeks,
      colorHex: colorHex ?? this.colorHex,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'classroom': classroom,
        'teacher': teacher,
        'dayOfWeek': dayOfWeek,
        'startPeriod': startPeriod,
        'endPeriod': endPeriod,
        'weeks': weeks,
        'colorHex': colorHex,
      };

  factory Course.fromJson(Map<String, dynamic> json) => Course(
        id: json['id'] as String,
        name: json['name'] as String,
        classroom: json['classroom'] as String? ?? '',
        teacher: json['teacher'] as String? ?? '',
        dayOfWeek: json['dayOfWeek'] as int,
        startPeriod: json['startPeriod'] as int,
        endPeriod: json['endPeriod'] as int,
        weeks: List<int>.from(json['weeks'] as List),
        colorHex: json['colorHex'] as String?,
      );

  @override
  String toString() =>
      'Course($name, $dayOfWeekText $periodText, $classroom, $weekTextCompressed)';
}
