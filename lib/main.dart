import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:todo/database/db_helper.dart';
import 'package:todo/services/notification_services.dart';
import 'package:todo/services/theme_services.dart';
import 'package:todo/ui/screens/home.dart';
import 'package:todo/ui/screens/notification_screen.dart';
import 'package:todo/ui/theme.dart';

Future<void> _initializeApp() async {
  try {
    await DBHelper().initDB();
  } catch (e) {
    debugPrint('Error DB: $e');
  }
  try {
    await GetStorage.init();
  } catch (e) {
    debugPrint('Error GetStorage: $e');
  }
  try {
    await NotifyHelper().initializeNotification();
    final tasks = await DBHelper().getTasks();
    await NotifyHelper().rescheduleAllReminders(tasks);
  } catch (e) {
    debugPrint('Error Notify: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeApp();
  final launchPayload = await NotifyHelper().getNotificationLaunchPayload();
  runApp(TODO(launchNotificationPayload: launchPayload));
}

class TODO extends StatefulWidget {
  const TODO({super.key, this.launchNotificationPayload});

  final String? launchNotificationPayload;

  @override
  State<TODO> createState() => _TODOState();
}

class _TODOState extends State<TODO> {
  @override
  void initState() {
    super.initState();
    _openLaunchNotificationIfNeeded();
  }

  void _openLaunchNotificationIfNeeded() {
    final payload = widget.launchNotificationPayload;
    if (payload == null || payload.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.to(() => NotificationScreen(payload: payload));
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TODO',
      theme: Themes.light,
      darkTheme: Themes.dark,
      themeMode: ThemeService().theme,
      home: const HomePage(),
    );
  }
}
