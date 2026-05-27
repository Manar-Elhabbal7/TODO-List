import 'package:todo/database/db_helper.dart';
import 'package:todo/services/notification_services.dart';
import 'package:get_storage/get_storage.dart';

/*
 1. initialize the database
 2. initialize the get storage
 3. initialize the notification services
 4. get the tasks from the database
 5. reschedule the reminders
 */

class AppInitializer {
  static Future<void> initialize() async {
    await DBHelper().initDB();
    await GetStorage.init();
    await NotifyHelper().initializeNotification();
    final tasks = await DBHelper().getTasks();
    await NotifyHelper().rescheduleAllReminders(tasks);
  }
}
