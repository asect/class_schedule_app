import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/schedule_provider.dart';
import '../models/schedule_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _totalWeeksController;
  late TextEditingController _accountNameController;
  late DateTime _semesterStart;
  late int _periodsPerDay;
  late Map<int, String> _periodTimes;

  @override
  void initState() {
    super.initState();
    final settings = context.read<ScheduleProvider>().settings;
    _totalWeeksController =
        TextEditingController(text: settings.totalWeeks.toString());
    _accountNameController =
        TextEditingController(text: settings.calendarAccountName ?? '课表助手');
    _semesterStart = settings.semesterStart;
    _periodsPerDay = settings.periodsPerDay;
    _periodTimes = Map.from(settings.periodTimes);
  }

  @override
  void dispose() {
    _totalWeeksController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        actions: [
          TextButton(
            onPressed: _saveSettings,
            child: const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('学期设置', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.calendar_today),
            title: const Text('学期开始日期'),
            subtitle: Text(DateFormat('yyyy年MM月dd日').format(_semesterStart)),
            trailing: const Icon(Icons.chevron_right),
            onTap: _pickSemesterStart,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _totalWeeksController,
            decoration: const InputDecoration(
              labelText: '总周数',
              hintText: '如：16',
              prefixIcon: Icon(Icons.view_week),
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _periodsPerDay,
            decoration: const InputDecoration(
              labelText: '每天节数',
              prefixIcon: Icon(Icons.schedule),
              border: OutlineInputBorder(),
            ),
            items: [8, 10, 11, 12].map((n) {
              return DropdownMenuItem(value: n, child: Text('$n 节'));
            }).toList(),
            onChanged: (v) {
              if (v != null) setState(() => _periodsPerDay = v);
            },
          ),
          const SizedBox(height: 24),
          Text('日历设置', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextFormField(
            controller: _accountNameController,
            decoration: const InputDecoration(
              labelText: '日历账户名',
              hintText: '如：课表助手',
              prefixIcon: Icon(Icons.account_circle),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          Text('节次时间', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            '点击修改每节课的上课时间',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 12),
          ...List.generate(_periodsPerDay, (i) {
            final period = i + 1;
            final time = _periodTimes[period] ?? '';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 16,
                  child: Text('$period', style: const TextStyle(fontSize: 14)),
                ),
                title: Text('第 $period 节'),
                trailing: Text(
                  time,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                onTap: () => _editPeriodTime(period),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
                ),
              ),
            );
          }),
          const SizedBox(height: 32),
          Text('关于', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.school, size: 48, color: Colors.green),
                  const SizedBox(height: 8),
                  const Text('课表助手',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('版本 1.0.0',
                      style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
                  const SizedBox(height: 8),
                  const Text(
                    '拍照识别课表，自动同步到系统日历',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickSemesterStart() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _semesterStart,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      helpText: '选择学期开始日期（选择第一周的周一）',
    );
    if (date != null) {
      final monday = date.subtract(Duration(days: date.weekday - 1));
      setState(() => _semesterStart = monday);
    }
  }

  void _editPeriodTime(int period) async {
    final controller = TextEditingController(text: _periodTimes[period] ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('设置第 $period 节时间'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: '如：08:00',
            labelText: '上课时间（HH:MM）',
          ),
          keyboardType: TextInputType.datetime,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => _periodTimes[period] = result);
    }
  }

  void _saveSettings() {
    final provider = context.read<ScheduleProvider>();
    final settings = ScheduleSettings(
      totalWeeks: int.tryParse(_totalWeeksController.text) ?? 16,
      semesterStart: _semesterStart,
      periodsPerDay: _periodsPerDay,
      periodTimes: _periodTimes,
      calendarAccountName: _accountNameController.text.trim(),
    );

    provider.updateSettings(settings);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('设置已保存'), backgroundColor: Colors.green),
    );
  }
}
