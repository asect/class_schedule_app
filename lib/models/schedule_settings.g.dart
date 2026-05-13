// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schedule_settings.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ScheduleSettingsAdapter extends TypeAdapter<ScheduleSettings> {
  @override
  final int typeId = 1;

  @override
  ScheduleSettings read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ScheduleSettings(
      totalWeeks: fields[0] as int,
      semesterStart: fields[1] as DateTime?,
      periodsPerDay: fields[2] as int,
      periodTimes: (fields[3] as Map?)?.cast<int, String>(),
      calendarAccountName: fields[4] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ScheduleSettings obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.totalWeeks)
      ..writeByte(1)
      ..write(obj.semesterStart)
      ..writeByte(2)
      ..write(obj.periodsPerDay)
      ..writeByte(3)
      ..write(obj.periodTimes)
      ..writeByte(4)
      ..write(obj.calendarAccountName);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScheduleSettingsAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
