/// Hive type adapter for Task model.
library;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hypemotiv/models/task.dart';

class TaskAdapter extends TypeAdapter<Task> {
  @override
  int get typeId => 0;

  @override
  void write(BinaryWriter writer, Task obj) {
    writer
      ..writeString(obj.id)
      ..writeString(obj.title)
      ..writeString(obj.emoji)
      ..writeBool(obj.completed)
      ..writeString(obj.completedAt?.toIso8601String() ?? '');
  }

  @override
  Task read(BinaryReader reader) {
    final id = reader.readString();
    final title = reader.readString();
    final emoji = reader.readString();
    final completed = reader.readBool();
    final completedAtStr = reader.readString();
    return Task(
      id: id,
      title: title,
      emoji: emoji,
      completed: completed,
      completedAt: completedAtStr.isNotEmpty
          ? DateTime.parse(completedAtStr)
          : null,
    );
  }
}
