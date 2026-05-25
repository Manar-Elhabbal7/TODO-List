import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:todo/database/db_helper.dart';
import 'package:todo/modules/task.dart';
import 'package:todo/services/notification_services.dart';

class TaskController extends GetxController {
 DBHelper dbHelper = DBHelper();
  @override
  void onReady() {
    super.onReady();
    getTasks();
  }

  var taskList = <Task>[].obs;

  Future<int> addTask({Task? task}) async {
    int id = await DBHelper().addTask(task: task!);
    getTasks(); // Refresh the list after adding
    return id;
  }

  // get all the data from table 
  void getTasks() async {
    List<Task> tasks = await DBHelper().getTasks();
    taskList.assignAll(tasks);
  }

  void deleteTask(int id) async {
    await NotifyHelper().cancelTaskReminder(id);
    await DBHelper().deleteTask(id);
    getTasks();
  }

  void markTaskCompleted(Task task, DateTime selectedDate) async {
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
      await DBHelper().addTask(task: clonedTask);

      // 2. Advance the original task's date to its next occurrence
      DateTime nextDate = selectedDate;
      if (task.repeat == 'Daily') {
        nextDate = nextDate.add(const Duration(days: 1));
      } else if (task.repeat == 'Weekly') {
        nextDate = nextDate.add(const Duration(days: 7));
      } else if (task.repeat == 'Monthly') {
        nextDate = DateTime(nextDate.year, nextDate.month + 1, nextDate.day);
      }
      
      await DBHelper().updateTaskDate(task.id!, DateFormat.yMd().format(nextDate));
      task.date = DateFormat.yMd().format(nextDate);
      await NotifyHelper().scheduleTaskReminder(task);
    } else {
      await DBHelper().markTaskCompleted(task.id!);
      await NotifyHelper().cancelTaskReminder(task.id!);
    }
    
    getTasks();
  }
}
