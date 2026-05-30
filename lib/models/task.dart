import 'package:hive/hive.dart';
part 'task.g.dart';
@HiveType(typeId: 0)
class Task extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String title;
  @HiveField(2) bool completed;
  @HiveField(3) DateTime createdAt;
  @HiveField(4) DateTime? dueDate;
  @HiveField(5) DateTime? completedAt;
  @HiveField(6) int priority;
  @HiveField(7) int points;
  Task({required this.id, required this.title, this.completed = false, required this.createdAt, this.dueDate, this.completedAt, this.priority = 0, this.points = 10});
}
