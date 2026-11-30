import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/profile_controller.dart';

class ProfilePhotoBottomSheet extends GetView<ProfileController> {
  const ProfilePhotoBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final canUseCamera = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ListTile(title: Text('Update profile photo')),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(kIsWeb ? 'Choose image file' : 'Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                controller.getImageFromGallery();
              },
            ),
            if (canUseCamera)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take a photo'),
                onTap: () {
                  Navigator.pop(context);
                  controller.getImageFromCamera();
                },
              ),
          ],
        ),
      ),
    );
  }
}
