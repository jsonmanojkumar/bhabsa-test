import '../../shared/style/workspace_palette.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../modules/app/controller/app_controller.dart';
import '../style/app_colors.dart';

Future exitApp(BuildContext context) {
  final AppController appController = Get.put(AppController());
  return showDialog(
    context: context,
    barrierColor: AppColors.black.withValues(alpha: 0.22),
    builder: (BuildContext context) {
      return AlertDialog(
        backgroundColor: WorkspacePalette.surface(context, AppColors.white),
        surfaceTintColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: WorkspacePalette.field(context, AppColors.body),
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                'assets/images/login_img.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.exit_to_app_rounded,
                  color: AppColors.primary1,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Exit Application',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: WorkspacePalette.text(context, AppColors.black1),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to exit/close the application?',
          style: TextStyle(
            fontSize: 14,
            color: WorkspacePalette.muted(context, AppColors.muteIconColor),
            height: 1.4,
          ),
        ),
        actions: <Widget>[
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.black1,
                    side: BorderSide(
                        color: WorkspacePalette.outline(
                            context, AppColors.white2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppColors.buttonRadius),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: Get.back,
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary1,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppColors.buttonRadius),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    elevation: 0,
                  ),
                  onPressed: () => (!kIsWeb) ? exit(0) : appController.logout(),
                  child: const Text('Exit'),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}
