import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:todo/database/db_helper.dart';
import 'package:todo/models/task.dart';
import 'package:todo/services/notification_services.dart';

class TaskController extends GetxController {
  final _dbHelper = DBHelper();
  @override
  void onReady() {
    super.onReady();
    getTasks();
  }

  var taskList = <Task>[].obs;

  Future<int> addTask({Task? task}) async {
    int id = await _dbHelper.addTask(task: task!);
    getTasks(); // Refresh the list after adding
    return id;
  }

  // get all the data from table
  Future<void> getTasks() async {
    taskList.assignAll(await _dbHelper.getTasks());
  }

  Future<void> deleteTask(int id) async {
    await NotifyHelper().cancelTaskReminder(id);
    await _dbHelper.deleteTask(id);
    getTasks();
  }

  Future<void> markTaskCompleted(Task task, DateTime selectedDate) async {
    if (task.repeat != 'None') {
      // 1. Create a cloned task for the current day marked as completed
      Task clonedTask = Task(
        title: task.title,
        note: task.note,
        isCompleted: 1,
        date: DateFormat.yMd().format(selectedDate),
        startTime: task.startTime,
        endTime: task.endTime,
        color: task.color,
        remind: task.remind,
        repeat: 'None', // Cloning it without repeat
      );
      await _dbHelper.addTask(task: clonedTask);

      // 2. Advance the original task's date to its next occurrence in the database
      DateTime nextDate = selectedDate;
      if (task.repeat == 'Daily') {
        nextDate = nextDate.add(const Duration(days: 1));
      } else if (task.repeat == 'Weekly') {
        nextDate = nextDate.add(const Duration(days: 7));
      } else if (task.repeat == 'Monthly') {
        nextDate = DateTime(nextDate.year, nextDate.month + 1, nextDate.day);
      }

      await _dbHelper.updateTaskDate(
        task.id!,
        DateFormat.yMd().format(nextDate),
      );
      task.date = DateFormat.yMd().format(nextDate);
      await NotifyHelper().scheduleTaskReminder(task);
    } else {
      await _dbHelper.markTaskCompleted(task.id!);
      await NotifyHelper().cancelTaskReminder(task.id!);
    }

    getTasks();
  }
}
