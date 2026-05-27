import 'package:flutter/material.dart';
import 'package:todo/core/app_intializer.dart';
import 'package:todo/services/notification_services.dart';
import 'package:todo/core/todo_app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppInitializer.initialize();
  final launchPayload = await NotifyHelper().getNotificationLaunchPayload();
  runApp(TODO(launchNotificationPayload: launchPayload));
}
