import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/course.dart';
import 'package:uuid/uuid.dart';

/// OCR 识别服务：从图片中识别课表结构
class OcrService {
  final _textRecognizer = TextRecognizer(script: TextRecognitionScript.chinese);
  final _uuid = const Uuid();

  /// 从图片文件识别课表，返回课程列表
  Future<List<Course>> recognizeScheduleFromImage(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);
    final recognizedText = await _textRecognizer.processImage(inputImage);
    return _parseScheduleText(recognizedText);
  }

  /// 从已识别文本解析课表
  List<Course> parseFromRecognizedText(RecognizedText recognizedText) {
    return _parseScheduleText(recognizedText);
  }

  /// 核心解析逻辑：从 OCR 结果提取课程信息
  List<Course> _parseScheduleText(RecognizedText recognizedText) {
    final courses = <Course>[];
    final blocks = recognizedText.blocks;

    // 收集所有文本行及其位置
    final lines = <_TextLine>[];
    for (final block in blocks) {
      for (final line in block.lines) {
        lines.add(_TextLine(
          text: line.text.trim(),
          boundingBox: line.boundingBox,
        ));
      }
    }

    if (lines.isEmpty) return courses;

    // 尝试识别表格结构
    // 策略1：按位置聚类识别行列
    final tableData = _extractTableStructure(lines);

    if (tableData.isNotEmpty) {
      courses.addAll(_parseTableData(tableData));
    }

    // 策略2：正则匹配常见课表格式
    if (courses.isEmpty) {
      courses.addAll(_parseByRegex(lines));
    }

    return courses;
  }

  /// 提取表格结构：根据文字位置聚类为行列
  List<List<String>> _extractTableStructure(List<_TextLine> lines) {
    if (lines.length < 5) return [];

    // 按 Y 坐标聚类为行
    lines.sort((a, b) => (a.boundingBox?.top ?? 0)
        .compareTo(b.boundingBox?.top ?? 0));

    final rows = <List<_TextLine>>[];
    List<_TextLine> currentRow = [lines.first];

    for (int i = 1; i < lines.length; i++) {
      final prevY = currentRow.last.boundingBox?.top ?? 0;
      final curY = lines[i].boundingBox?.top ?? 0;
      final height = lines[i].boundingBox?.height ?? 20;

      // 如果 Y 坐标差距小于行高的一半，认为是同一行
      if ((curY - prevY).abs() < height * 0.6) {
        currentRow.add(lines[i]);
      } else {
        // 同一行内按 X 坐标排序
        currentRow
            .sort((a, b) => (a.boundingBox?.left ?? 0).compareTo(b.boundingBox?.left ?? 0));
        rows.add(currentRow);
        currentRow = [lines[i]];
      }
    }
    currentRow.sort((a, b) =>
        (a.boundingBox?.left ?? 0).compareTo(b.boundingBox?.left ?? 0));
    rows.add(currentRow);

    // 转为字符串表格
    return rows.map((row) => row.map((l) => l.text).toList()).toList();
  }

  /// 解析表格数据为课程列表
  List<Course> _parseTableData(List<List<String>> tableData) {
    final courses = <Course>[];

    // 假设第一行是星期标题，第一列是节次
    if (tableData.length < 2) return courses;

    // 查找星期行
    int headerRow = -1;
    for (int r = 0; r < min(3, tableData.length); r++) {
      final rowText = tableData[r].join(' ');
      if (rowText.contains('一') ||
          rowText.contains('二') ||
          rowText.contains('星期') ||
          rowText.contains('Mon') ||
          rowText.contains('周一')) {
        headerRow = r;
        break;
      }
    }

    if (headerRow < 0) headerRow = 0;

    // 遍历数据行
    for (int r = headerRow + 1; r < tableData.length; r++) {
      final row = tableData[r];
      if (row.isEmpty) continue;

      // 尝试从第一列提取节次
      int? startPeriod = _extractPeriodNumber(row.first);

      for (int c = 1; c < row.length && c <= 7; c++) {
        final cellText = row[c];
        if (cellText.isEmpty || cellText.length < 2) continue;

        // 解析单元格内容
        final courseInfo = _parseCourseCell(cellText, c);
        if (courseInfo != null) {
          courses.add(Course(
            id: _uuid.v4(),
            name: courseInfo['name']!,
            classroom: courseInfo['classroom'] ?? '',
            teacher: courseInfo['teacher'] ?? '',
            dayOfWeek: c,
            startPeriod: startPeriod ?? (r - headerRow),
            endPeriod: startPeriod ?? (r - headerRow),
            weeks: courseInfo['weeks'] ?? List.generate(16, (i) => i + 1),
          ));
        }
      }
    }

    return _mergeConsecutivePeriods(courses);
  }

  /// 解析课程单元格
  Map<String, dynamic>? _parseCourseCell(String cellText, int dayOfWeek) {
    if (cellText.trim().isEmpty || cellText.trim().length < 2) return null;

    final text = cellText.trim();
    String name = text;
    String classroom = '';
    String teacher = '';
    List<int> weeks = List.generate(16, (i) => i + 1);

    // 提取教室：通常在括号内或含"楼""室""教"等
    final classroomPatterns = [
      RegExp(r'[\(（]([^)）]+)[\)）]'), // 括号内容
      RegExp(r'[\u4e00-\u9fa5]*\d+[\u4e00-\u9fa5]*楼[\u4e00-\u9fa5]*'),
      RegExp(r'[\u4e00-\u9fa5]*\d+室'),
      RegExp(r'[A-Z]\d{2,}'),
    ];

    for (final pattern in classroomPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        classroom = match.group(0) ?? '';
        name = name.replaceFirst(classroom, '').trim();
        break;
      }
    }

    // 提取教师：通常含"老师""教授"或在最后
    final teacherMatch = RegExp(r'([\u4e00-\u9fa5]{2,4})(老师|教授|讲师)?')
        .firstMatch(text.split(RegExp(r'[\s\n]')).last);
    if (teacherMatch != null && text.split(RegExp(r'[\s\n]')).length > 1) {
      teacher = teacherMatch.group(0) ?? '';
    }

    // 提取周次：如 "1-16周" "1-8,10-16周"
    final weekMatch = RegExp(r'(\d[\d,\-~～]+)周').firstMatch(text);
    if (weekMatch != null) {
      weeks = _parseWeekRange(weekMatch.group(1) ?? '');
      name = name.replaceAll(weekMatch.group(0)!, '').trim();
    }

    // 清理课程名
    name = name
        .replaceAll(RegExp(r'[\s\n]+'), ' ')
        .replaceAll(RegExp(r'^[\s,，\-]+|[\s,，\-]+$'), '')
        .trim();

    if (name.isEmpty) return null;

    return {
      'name': name,
      'classroom': classroom,
      'teacher': teacher,
      'weeks': weeks,
    };
  }

  /// 正则匹配解析（备用策略）
  List<Course> _parseByRegex(List<_TextLine> lines) {
    final courses = <Course>[];
    final fullText = lines.map((l) => l.text).join('\n');

    // 匹配模式：课程名 + 教室 + 周次 + 星期 + 节次
    final patterns = [
      // 模式1：课程名 星期X 第X-X节 教室 X-X周
      RegExp(
          r'([\u4e00-\u9fa5A-Za-z]+)\s*星期([一二三四五六日])\s*第?(\d+)-?(\d+)?节?\s*(\S+)?\s*(\d[\d,\-~～]+)?周?'),
      // 模式2：表格形式，逐行解析
      RegExp(
          r'([\u4e00-\u9fa5A-Za-z]{2,})\s+([\u4e00-\u9fa5\d]+楼?\d*室?)\s+(\d+)-(\d+)周'),
    ];

    for (final pattern in patterns) {
      for (final match in pattern.allMatches(fullText)) {
        final name = match.group(1)?.trim() ?? '';
        if (name.length < 2) continue;

        int dayOfWeek = 1;
        int startPeriod = 1;
        int endPeriod = 1;
        String classroom = '';
        List<int> weeks = List.generate(16, (i) => i + 1);

        if (match.groupCount >= 4) {
          // 解析星期
          final dayStr = match.group(2);
          if (dayStr != null) {
            const dayMap = {
              '一': 1, '二': 2, '三': 3, '四': 4,
              '五': 5, '六': 6, '日': 7,
            };
            dayOfWeek = dayMap[dayStr] ?? 1;
          }

          startPeriod = int.tryParse(match.group(3) ?? '1') ?? 1;
          endPeriod = int.tryParse(match.group(4) ?? '$startPeriod') ??
              startPeriod;
          classroom = match.group(5) ?? '';
          if (match.group(6) != null) {
            weeks = _parseWeekRange(match.group(6)!);
          }
        }

        courses.add(Course(
          id: _uuid.v4(),
          name: name,
          classroom: classroom,
          teacher: '',
          dayOfWeek: dayOfWeek,
          startPeriod: startPeriod,
          endPeriod: endPeriod,
          weeks: weeks,
        ));
      }
    }

    return courses;
  }

  /// 解析周次范围，如 "1-16" "1-8,10-16" "1,3,5"
  List<int> _parseWeekRange(String range) {
    final weeks = <int>[];
    final parts = range.split(RegExp(r'[,，]'));
    for (final part in parts) {
      final trimmed = part.trim();
      if (trimmed.contains('-') || trimmed.contains('~') || trimmed.contains('～')) {
        final sep = RegExp(r'[-~～]');
        final nums = trimmed.split(sep);
        if (nums.length == 2) {
          final start = int.tryParse(nums[0].trim());
          final end = int.tryParse(nums[1].trim());
          if (start != null && end != null) {
            for (int i = start; i <= end; i++) {
              weeks.add(i);
            }
          }
        }
      } else {
        final num = int.tryParse(trimmed);
        if (num != null) weeks.add(num);
      }
    }
    return weeks.isEmpty ? List.generate(16, (i) => i + 1) : weeks;
  }

  /// 提取节次数字
  int? _extractPeriodNumber(String text) {
    final match = RegExp(r'第?(\d+)节?').firstMatch(text);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '');
    }
    return int.tryParse(text);
  }

  /// 合并连续节次的同一课程
  List<Course> _mergeConsecutivePeriods(List<Course> courses) {
    if (courses.length < 2) return courses;

    courses.sort((a, b) {
      if (a.dayOfWeek != b.dayOfWeek) return a.dayOfWeek.compareTo(b.dayOfWeek);
      return a.startPeriod.compareTo(b.startPeriod);
    });

    final merged = <Course>[];
    var current = courses.first;

    for (int i = 1; i < courses.length; i++) {
      final next = courses[i];
      if (current.name == next.name &&
          current.dayOfWeek == next.dayOfWeek &&
          current.classroom == next.classroom &&
          next.startPeriod == current.endPeriod + 1 &&
          _listEquals(current.weeks, next.weeks)) {
        // 合并
        current = current.copyWith(endPeriod: next.endPeriod);
      } else {
        merged.add(current);
        current = next;
      }
    }
    merged.add(current);

    return merged;
  }

  bool _listEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    final sa = List<int>.from(a)..sort();
    final sb = List<int>.from(b)..sort();
    for (int i = 0; i < sa.length; i++) {
      if (sa[i] != sb[i]) return false;
    }
    return true;
  }

  void dispose() {
    _textRecognizer.close();
  }
}

/// 内部文本行数据
class _TextLine {
  final String text;
  final Rect? boundingBox;

  _TextLine({required this.text, this.boundingBox});
}
