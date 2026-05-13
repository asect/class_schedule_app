import 'package:flutter/material.dart';

/// 课程颜色工具
class CourseColors {
  static const List<String> palette = [
    '#FF6B6B', // 红
    '#4ECDC4', // 青
    '#45B7D1', // 蓝
    '#96CEB4', // 绿
    '#FFEAA7', // 黄
    '#DDA0DD', // 紫
    '#FF8A5C', // 橙
    '#A8E6CF', // 薄荷
    '#FFB3BA', // 粉
    '#BADCFF', // 天蓝
    '#F0E68C', // 卡其
    '#E8B4B8', // 玫瑰
  ];

  static Color hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  static String colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  /// 根据索引自动分配颜色
  static String autoColor(int index) {
    return palette[index % palette.length];
  }

  static Color colorWithOpacity(String hex, double opacity) {
    return hexToColor(hex).withValues(alpha: opacity);
  }
}

/// 节次时间映射
class PeriodTimes {
  static const defaultTimes = {
    1: '08:00-08:45',
    2: '08:55-09:40',
    3: '10:00-10:45',
    4: '10:55-11:40',
    5: '14:00-14:45',
    6: '14:55-15:40',
    7: '16:00-16:45',
    8: '16:55-17:40',
    9: '19:00-19:45',
    10: '19:55-20:40',
  };

  static String getTime(int period) {
    return defaultTimes[period] ?? '';
  }

  static String getStartTime(int period) {
    final time = defaultTimes[period];
    if (time == null) return '';
    return time.split('-').first;
  }

  static String getEndTime(int period) {
    final time = defaultTimes[period];
    if (time == null) return '';
    return time.split('-').last;
  }
}
