import 'package:equipment_loan_v1_starter_app/battery_check.dart';
import 'package:equipment_loan_v1_starter_app/condition_photo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';

import 'dart:io';

class ConditionPhotoResult {
  final XFile? photo;

  const ConditionPhotoResult({this.photo});
}

class ConditionPhotoScreen extends StatefulWidget {
  final String itemId;
  final String itemName;
  final String borrowerName;

  const ConditionPhotoScreen({
    super.key,
    required this.itemId,
    required this.itemName,
    required this.borrowerName,
  });

  @override
  State<StatefulWidget> createState() {
    return _ConditionPhotoScreenState();
  }
}

class _ConditionPhotoScreenState extends State<ConditionPhotoScreen> {
  XFile? conditionPhoto;

  Future<void> takePhoto() async {
    BatteryCheck batteryCheck = BatteryCheck();
    bool? canUseCamera = await batteryCheck.canUseCamera();
    if (!mounted) return;

    if (canUseCamera == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Battery level could not be retrieved.")),
      );

      return;
    }

    if (!canUseCamera) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("At least 15% battery is required to use the camera."),
        ),
      );

      return;
    }

    try {
      ConditionPhoto photoService = ConditionPhoto();

      final XFile? photo = await photoService.captureConditionPhoto();

      if (!mounted || photo == null) return;

      setState(() {
        conditionPhoto = photo;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;

      if (e.code == "camera_access_denied") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Camera permission denied")),
        );
      } else if (e.code == "camera_access_restricted") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Camera access restricted")),
        );
      } else if (e.code == "no_available_camera") {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("No available camera")));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Something went wrong.")));
      }

      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = conditionPhoto;
    return Scaffold(
      appBar: AppBar(title: const Text("Condition Photo")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              title: Text(widget.itemName),
              subtitle: Text(
                "ID: ${widget.itemId}\nBorrower: ${widget.borrowerName}",
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Take a photo to document the equipment's condition, "
            "or continue without one.",
          ),
          const SizedBox(height: 8),

          if (photo != null) ...[
            Image.file(File(photo.path), height: 250, fit: BoxFit.contain),
            const SizedBox(height: 8),
          ],

          OutlinedButton.icon(
            onPressed: takePhoto,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(conditionPhoto == null ? "Take Photo" : "Retake Photo"),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () =>
              Navigator.pop(context, ConditionPhotoResult(photo: photo)),
          child: Text("Continue"),
        ),
      ),
    );
  }
}
