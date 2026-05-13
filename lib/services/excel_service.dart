import 'dart:io';
import 'package:excel/excel.dart';
import 'package:uuid/uuid.dart';
import '../models/course.dart';

/// Excel 文件解析服务
class ExcelService {
  final _uuid = const Uuid();

  /// 从 Excel 文件解析课表
  Future<List<Course>> parseExcelFile(File file) async {
    final bytes = await file.readAsBytes();
    final excel = Excel.decodeBytes(bytes);

    final courses = <Course>[];

    for (final table in excel.tables.keys) {
      final sheet = excel.tables[table];
      if (sheet == null) continue;

      final parsed = _parseSheet(sheet);
      if (parsed.isNotEmpty) {
        courses.addAll(parsed);
        break; // 只取第一个有数据的 sheet
      }
    }

    return courses;
  }

  List<Course> _parseSheet(Sheet sheet) {
    final courses = <Course>[];
    final maxRow = sheet.maxRows;
    final maxCol = sheet.maxColumns;

    if (maxRow < 3 || maxCol < 3) return courses;

    // 读取所有单元格数据
    final data = <List<String>>[];
    for (int r = 0; r < maxRow; r++) {
      final row = <String>[];
      for (int c = 0; c < maxCol; c++) {
        final cell = sheet.cell(
            CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r));
        row.add(cell.value?.toString().trim() ?? '');
      }
      data.add(row);
    }

    // 查找表头行（含"星期""周一"等）
    int headerRow = -1;
    for (int r = 0; r < min(3, maxRow); r++) {
      final rowText = data[r].join(' ');
      if (rowText.contains('一') ||
          rowText.contains('星期') ||
          rowText.contains('Mon')) {
        headerRow = r;
        break;
      }
    }

    if (headerRow < 0) headerRow = 0;

    // 解析星期映射
    final dayMap = <int, int>{}; // 列索引 -> 星期几
    final headerRow_ = data[headerRow];
    for (int c = 1; c < headerRow_.length; c++) {
      final text = headerRow_[c];
      if (text.contains('一') || text.contains('Mon')) dayMap[c] = 1;
      if (text.contains('二') || text.contains('Tue')) dayMap[c] = 2;
      if (text.contains('三') || text.contains('Wed')) dayMap[c] = 3;
      if (text.contains('四') || text.contains('Thu')) dayMap[c] = 4;
      if (text.contains('五') || text.contains('Fri')) dayMap[c] = 5;
      if (text.contains('六') || text.contains('Sat')) dayMap[c] = 6;
      if (text.contains('日') || text.contains('天') || text.contains('Sun')) {
        dayMap[c] = 7;
      }
    }

    // 如果没有找到星期映射，按列序号假设
    if (dayMap.isEmpty) {
      for (int c = 1; c < min(8, maxCol); c++) {
        dayMap[c] = c;
      }
    }

    // 解析数据行
    for (int r = headerRow + 1; r < maxRow; r++) {
      final row = data[r];
      if (row.isEmpty) continue;

      // 提取节次
      int? period = _extractPeriod(row.first);
      if (period == null) period = r - headerRow;

      for (final entry in dayMap.entries) {
        final col = entry.key;
        final day = entry.value;
        if (col >= row.length) continue;

        final cellText = row[col];
        if (cellText.isEmpty || cellText.length < 2) continue;

        final info = _parseCellContent(cellText);
        if (info != null) {
          courses.add(Course(
            id: _uuid.v4(),
            name: info['name']!,
            classroom: info['classroom'] ?? '',
            teacher: info['teacher'] ?? '',
            dayOfWeek: day,
            startPeriod: period,
            endPeriod: period,
            weeks: info['weeks'] ?? List.generate(16, (i) => i + 1),
          ));
        }
      }
    }

    return _mergeConsecutive(courses);
  }

  Map<String, dynamic>? _parseCellContent(String text) {
    if (text.trim().length < 2) return null;

    final lines = text.split(RegExp(r'[\n\r]+'));
    String name = '';
    String classroom = '';
    String teacher = '';
    List<int> weeks = List.generate(16, (i) => i + 1);

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      if (name.isEmpty) {
        name = trimmed;
      } else if (trimmed.contains('楼') ||
          trimmed.contains('室') ||
          RegExp(r'^[A-Z]\d').hasMatch(trimmed)) {
        classroom = trimmed;
      } else if (trimmed.contains('周')) {
        weeks = _parseWeekRange(trimmed);
      } else if (trimmed.length <= 4 &&
          RegExp(r'^[\u4e00-\u9fa5]+$').hasMatch(trimmed)) {
        teacher = trimmed;
      }
    }

    if (name.isEmpty) return null;
    return {
      'name': name,
      'classroom': classroom,
      'teacher': teacher,
      'weeks': weeks,
    };
  }

  int? _extractPeriod(String text) {
    final match = RegExp(r'第?(\d+)节?').firstMatch(text);
    return match != null ? int.tryParse(match.group(1) ?? '') : int.tryParse(text);
  }

  List<int> _parseWeekRange(String range) {
    final weeks = <int>[];
    final cleaned = range.replaceAll('周', '').trim();
    final parts = cleaned.split(RegExp(r'[,，]'));
    for (final part in parts) {
      if (part.contains('-') || part.contains('~')) {
        final nums = part.split(RegExp(r'[-~]'));
        if (nums.length == 2) {
          final s = int.tryParse(nums[0].trim());
          final e = int.tryParse(nums[1].trim());
          if (s != null && e != null) {
            for (int i = s; i <= e; i++) weeks.add(i);
          }
        }
      } else {
        final n = int.tryParse(part.trim());
        if (n != null) weeks.add(n);
      }
    }
    return weeks.isEmpty ? List.generate(16, (i) => i + 1) : weeks;
  }

  List<Course> _mergeConsecutive(List<Course> courses) {
    if (courses.length < 2) return courses;
    courses.sort((a, b) {
      if (a.dayOfWeek != b.dayOfWeek) return a.dayOfWeek.compareTo(b.dayOfWeek);
      return a.startPeriod.compareTo(b.startPeriod);
    });
    final merged = <Course>[courses.first];
    for (int i = 1; i < courses.length; i++) {
      final last = merged.last;
      final cur = courses[i];
      if (last.name == cur.name &&
          last.dayOfWeek == cur.dayOfWeek &&
          last.classroom == cur.classroom &&
          cur.startPeriod == last.endPeriod + 1) {
        merged[merged.length - 1] = last.copyWith(endPeriod: cur.endPeriod);
      } else {
        merged.add(cur);
      }
    }
    return merged;
  }

  int min(int a, int b) => a < b ? a : b;
}
