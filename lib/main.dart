import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:todo/database/db_helper.dart';
import 'package:todo/services/notification_services.dart';
import 'package:todo/services/theme_services.dart';
import 'package:todo/ui/screens/home.dart';
import 'package:todo/ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TODO());
}

class TODO extends StatefulWidget {
  const TODO({super.key});

  @override
  State<TODO> createState() => _TODOState();
}

class _TODOState extends State<TODO> {
  Future<void>? _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _initializeAll();
  }

  Future<void> _initializeAll() async {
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            home: Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        
        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'TODO',
          theme: Themes.light,
          darkTheme: Themes.dark,
          themeMode: ThemeService().theme,
          home: const HomePage(),
        );
      },
    );
  }
}