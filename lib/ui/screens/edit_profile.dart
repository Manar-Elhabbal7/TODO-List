import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:todo/controllers/profile_controller.dart';
import 'package:todo/ui/theme.dart';
import 'package:todo/ui/widgets/button.dart';
import 'package:todo/ui/widgets/input_field.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final ProfileController _profileController = Get.find<ProfileController>();
  final TextEditingController _nameController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  String? _selectedImagePath;

  @override
  void initState() {
    super.initState();
    _nameController.text = _profileController.name.value;
    _selectedImagePath = _profileController.imagePath.value;
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedImagePath = image.path;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: context.theme.colorScheme.surface,
        leading: GestureDetector(
          onTap: () => Get.back(),
          child: Icon(
            Icons.arrow_back_ios,
            size: 20,
            color: Get.isDarkMode ? Colors.white : Colors.black,
          ),
        ),
      ),
      body: Container(
        padding: const EdgeInsets.only(left: 20, right: 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('Edit Profile', style: headingStyle),
              const SizedBox(height: 30),
              GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: primaryClr,
                      backgroundImage:
                          _selectedImagePath != null &&
                              _selectedImagePath!.isNotEmpty
                          ? FileImage(File(_selectedImagePath!))
                          : null,
                      child:
                          _selectedImagePath == null ||
                              _selectedImagePath!.isEmpty
                          ? const Icon(
                              Icons.person,
                              size: 60,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Get.isDarkMode ? darkGreyClr : Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: primaryClr, width: 2),
                        ),
                        child: Icon(
                          Icons.camera_alt,
                          color: primaryClr,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              InputField(
                title: 'Name',
                hint: 'Enter your name',
                controller: _nameController,
              ),
              const SizedBox(height: 40),
              MyButton(
                label: 'Save Profile',
                onTap: () {
                  if (_nameController.text.isNotEmpty) {
                    _profileController.updateName(_nameController.text);
                  }
                  if (_selectedImagePath != null) {
                    _profileController.updateImagePath(_selectedImagePath!);
                  }
                  Get.back();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
