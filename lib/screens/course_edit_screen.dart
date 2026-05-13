import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/schedule_provider.dart';
import '../models/course.dart';
import '../utils/course_colors.dart';

class CourseEditScreen extends StatefulWidget {
  final Course? course;

  const CourseEditScreen({super.key, this.course});

  @override
  State<CourseEditScreen> createState() => _CourseEditScreenState();
}

class _CourseEditScreenState extends State<CourseEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _classroomController;
  late TextEditingController _teacherController;
  late int _dayOfWeek;
  late int _startPeriod;
  late int _endPeriod;
  late List<int> _weeks;
  String? _colorHex;
  bool _isAllWeeks = true;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    _nameController = TextEditingController(text: c?.name ?? '');
    _classroomController = TextEditingController(text: c?.classroom ?? '');
    _teacherController = TextEditingController(text: c?.teacher ?? '');
    _dayOfWeek = c?.dayOfWeek ?? 1;
    _startPeriod = c?.startPeriod ?? 1;
    _endPeriod = c?.endPeriod ?? 2;
    _weeks = c?.weeks ?? List.generate(16, (i) => i + 1);
    _colorHex = c?.colorHex;
    _isAllWeeks = _weeks.length == 16 && _weeks.last == 16;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _classroomController.dispose();
    _teacherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.course != null;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? '编辑课程' : '添加课程'),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _deleteCourse,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: '课程名称 *',
                hintText: '如：高等数学',
                prefixIcon: Icon(Icons.book),
                border: OutlineInputBorder(),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? '请输入课程名称' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _classroomController,
              decoration: const InputDecoration(
                labelText: '教室',
                hintText: '如：教学楼A301',
                prefixIcon: Icon(Icons.room),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _teacherController,
              decoration: const InputDecoration(
                labelText: '教师',
                hintText: '如：张老师',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            Text('上课时间', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: List.generate(7, (i) {
                final day = i + 1;
                final labels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
                return ChoiceChip(
                  label: Text(labels[i]),
                  selected: _dayOfWeek == day,
                  onSelected: (selected) {
                    if (selected) setState(() => _dayOfWeek = day);
                  },
                );
              }),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _startPeriod,
                    decoration: const InputDecoration(
                      labelText: '开始节次',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(12, (i) {
                      return DropdownMenuItem(
                        value: i + 1,
                        child: Text('第 ${i + 1} 节'),
                      );
                    }),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _startPeriod = v;
                          if (_endPeriod < v) _endPeriod = v;
                        });
                      }
                    },
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('—', style: TextStyle(fontSize: 20)),
                ),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _endPeriod,
                    decoration: const InputDecoration(
                      labelText: '结束节次',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(12, (i) {
                      final p = i + 1;
                      return DropdownMenuItem(
                        value: p,
                        enabled: p >= _startPeriod,
                        child: Text('第 $p 节'),
                      );
                    }),
                    onChanged: (v) {
                      if (v != null && v >= _startPeriod) {
                        setState(() => _endPeriod = v);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('上课周次', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('全学期（1-16周）'),
              value: _isAllWeeks,
              onChanged: (v) {
                setState(() {
                  _isAllWeeks = v;
                  if (v) _weeks = List.generate(16, (i) => i + 1);
                });
              },
            ),
            if (!_isAllWeeks) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(16, (i) {
                  final week = i + 1;
                  final selected = _weeks.contains(week);
                  return FilterChip(
                    label: Text('$week'),
                    selected: selected,
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _weeks.add(week);
                        } else {
                          _weeks.remove(week);
                        }
                        _weeks.sort();
                      });
                    },
                  );
                }),
              ),
            ],
            const SizedBox(height: 24),
            Text('显示颜色', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: CourseColors.palette.map((hex) {
                final color = CourseColors.hexToColor(hex);
                final isSelected = _colorHex == hex;
                return GestureDetector(
                  onTap: () => setState(() => _colorHex = hex),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(color: Colors.black, width: 3)
                          : null,
                      boxShadow: isSelected
                          ? [BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 6)]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _saveCourse,
              icon: const Icon(Icons.save),
              label: const Text('保存'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _saveCourse() {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<ScheduleProvider>();
    final course = Course(
      id: widget.course?.id ?? const Uuid().v4(),
      name: _nameController.text.trim(),
      classroom: _classroomController.text.trim(),
      teacher: _teacherController.text.trim(),
      dayOfWeek: _dayOfWeek,
      startPeriod: _startPeriod,
      endPeriod: _endPeriod,
      weeks: List<int>.from(_weeks),
      colorHex: _colorHex,
    );

    if (widget.course != null) {
      provider.updateCourse(course);
    } else {
      provider.addCourse(course);
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('保存成功'), backgroundColor: Colors.green),
    );
  }

  void _deleteCourse() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除课程'),
        content: Text('确定要删除「${widget.course!.name}」吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('取消')),
          TextButton(
            onPressed: () {
              context.read<ScheduleProvider>().deleteCourse(widget.course!.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }
}
