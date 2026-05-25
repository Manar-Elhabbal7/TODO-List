import 'package:date_picker_timeline/date_picker_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:todo/controllers/task_controller.dart';
import 'package:todo/modules/task.dart';
import 'package:todo/services/theme_services.dart';
import 'package:todo/ui/screens/add_task.dart';
import 'package:todo/ui/size_config.dart';
import 'package:todo/ui/theme.dart';
import 'dart:io';
import 'package:todo/controllers/profile_controller.dart';
import 'package:todo/ui/screens/edit_profile.dart';
import 'package:todo/ui/widgets/task_tile.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TaskController _taskController = Get.put(TaskController());
  final ProfileController _profileController = Get.put(ProfileController());
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    SizeConfig().init(context);
    return Scaffold(
      appBar: _appBar(),
      backgroundColor: context.theme.colorScheme.surface,
      body: Column(
        children: [
          _addTaskBar(),
          _addDateBar(),
          const SizedBox(height: 10),
          _showTasks(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Get.to(() => const AddTaskPage());
          _taskController.getTasks();
        },
        backgroundColor: primaryClr,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _showTasks() {
    return Expanded(
      child: Obx(() {
        // Filter tasks first to avoid building empty containers
        var filteredList = _taskController.taskList.where((task) {
          // 1. Exact date match (handles non-repeating tasks, including our completed clones)
          if (task.date == DateFormat.yMd().format(_selectedDate)) {
            return true;
          }

          // 2. Handle repeating tasks
          try {
            DateTime taskDate = DateFormat.yMd().parse(task.date!);
            
            // Normalize selected date to avoid time-of-day comparison issues
            DateTime normalizedSelected = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
            DateTime normalizedTask = DateTime(taskDate.year, taskDate.month, taskDate.day);

            // If the selected date is before the task's next occurrence date, don't show it!
            if (normalizedSelected.isBefore(normalizedTask)) {
              return false;
            }

            if (task.repeat == 'Daily') {
              return true;
            }
            if (task.repeat == 'Weekly') {
              if (normalizedSelected.difference(normalizedTask).inDays % 7 == 0) {
                return true;
              }
            }
            if (task.repeat == 'Monthly') {
              if (normalizedSelected.day == normalizedTask.day) {
                return true;
              }
            }
          } catch (e) {
            // If parsing fails, fall back to simple string comparison already done above
          }

          return false;
        }).toList();

        if (filteredList.isEmpty) {
          return _noTaskMsg();
        } else {
          return AnimationLimiter(
            child: ListView.builder(
              itemCount: filteredList.length,
              itemBuilder: (_, index) {
                Task task = filteredList[index];
                return AnimationConfiguration.staggeredList(
                  position: index,
                  duration: const Duration(milliseconds: 375),
                  child: SlideAnimation(
                    horizontalOffset: 50.0,
                    child: FadeInAnimation(
                      child: GestureDetector(
                        onTap: () {
                          _showBottomSheet(context, task);
                        },
                        child: TaskTile(task),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        }
      }),
    );
  }

  Widget _noTaskMsg() {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.task_outlined,
              size: 100,
              color: primaryClr.withValues(alpha: 0.5),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Text(
                "You don't have any tasks for this day yet!",
                textAlign: TextAlign.center,
                style: subTitleStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _addDateBar() {
    return Container(
      margin: const EdgeInsets.only(top: 20, left: 20),
      child: DatePicker(
        DateTime.now(),
        height: 100,
        width: 80,
        initialSelectedDate: DateTime.now(),
        selectionColor: primaryClr,
        selectedTextColor: Colors.white,
        dateTextStyle: GoogleFonts.lato(
          textStyle: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        dayTextStyle: GoogleFonts.lato(
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        monthTextStyle: GoogleFonts.lato(
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        onDateChange: (date) {
          setState(() {
            _selectedDate = date;
          });
        },
      ),
    );
  }

  Widget _addTaskBar() {
    return Container(
      margin: const EdgeInsets.only(left: 20, right: 20, top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(() => Text(
                    'Hello, ${_profileController.name.value}',
                    style: subHeadingStyle,
                  )),
              Text(
                DateFormat.yMMMMd().format(DateTime.now()),
                style: subHeadingStyle.copyWith(fontSize: 16),
              ),
              Text(
                'Today',
                style: headingStyle,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showBottomSheet(BuildContext context, Task task) {
    Get.bottomSheet(
      Container(
        width: SizeConfig.screenWidth,
        padding: const EdgeInsets.only(top: 4),
        height: task.isCompleted == 1
            ? SizeConfig.screenHeight * 0.24
            : SizeConfig.screenHeight * 0.32,
        decoration: BoxDecoration(
          color: Get.isDarkMode ? darkGreyClr : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 6,
              width: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: Get.isDarkMode ? Colors.grey[600] : Colors.grey[300],
              ),
            ),
            const Spacer(),
            task.isCompleted == 1
                ? Container()
                : _bottomSheetButton(
                    label: 'Task Completed',
                    onTap: () {
                      _taskController.markTaskCompleted(task, _selectedDate);
                      Get.back();
                    },
                    clr: primaryClr,
                    context: context,
                  ),
            _bottomSheetButton(
              label: 'Delete Task',
              onTap: () {
                _taskController.deleteTask(task.id!);
                Get.back();
              },
              clr: Colors.red[300]!,
              context: context,
            ),
            const SizedBox(height: 20),
            _bottomSheetButton(
              label: 'Close',
              onTap: () {
                Get.back();
              },
              clr: Colors.red[300]!,
              isClose: true,
              context: context,
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _bottomSheetButton({
    required String label,
    required Function()? onTap,
    required Color clr,
    bool isClose = false,
    required BuildContext context,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        height: 55,
        width: SizeConfig.screenWidth * 0.9,
        decoration: BoxDecoration(
          border: Border.all(
            width: 2,
            color: isClose == true
                ? Get.isDarkMode
                    ? Colors.grey[600]!
                    : Colors.grey[300]!
                : clr,
          ),
          borderRadius: BorderRadius.circular(20),
          color: isClose == true ? Colors.transparent : clr,
        ),
        child: Center(
          child: Text(
            label,
            style:
                isClose ? titleStyle : titleStyle.copyWith(color: Colors.white),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: context.theme.colorScheme.surface,
      leading: GestureDetector(
        onTap: () {
          ThemeService().switchTheme();
        },
        child: Icon(
          Get.isDarkMode ? Icons.wb_sunny_outlined : Icons.nightlight_round,
          size: 20,
          color: Get.isDarkMode ? Colors.white : Colors.black,
        ),
      ),
      //TODO: ADD PROFILE PICTURE HERE
      actions: [
        GestureDetector(
          onTap: () {
            Get.to(() => const EditProfilePage());
          },
          child: Obx(() => CircleAvatar(
                radius: 16,
                backgroundColor: primaryClr,
                backgroundImage: _profileController.imagePath.value.isNotEmpty
                    ? FileImage(File(_profileController.imagePath.value))
                    : null,
                child: _profileController.imagePath.value.isEmpty
                    ? const Icon(Icons.person, size: 20, color: Colors.white)
                    : null,
              )),
        ),
        const SizedBox(width: 20),
      ],
    );
  }
}
