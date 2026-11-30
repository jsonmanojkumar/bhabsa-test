import '../../../shared/style/workspace_palette.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../shared/style/app_style.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/app_update_dialog.dart';
import '../../../shared/widgets/premium_app_bar.dart';

class AppUpdate extends StatelessWidget {
  const AppUpdate({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WorkspacePalette.canvas(context, AppColors.white),
      appBar: const PremiumAppBar(
        title: 'App update',
        showBackButton: false,
        showSearchField: false,
        showSearchIconButton: false,
        showNotificationButton: false,
        showCartButton: false,
        showMenuButton: false,
        showProfileMenu: false,
      ),
      body: ResponsiveContent(
        addHorizontalPadding: true,
        child: Container(
          width: double.infinity,
          padding: AppPadding().pagePadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset('assets/images/app_update.png'),
              Text(
                'Time to update!'.toUpperCase(),
              ),
              const SizedBox(height: 20.0),
              const Text(
                'We added lots of new features and\nfix some bugs to make your experience as smooth as possible !!',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20.0),
              SizedBox(
                width: 220,
                child: CupertinoButton(
                  padding: const EdgeInsets.only(top: 16.0, bottom: 16.0),
                  onPressed: () => AppUpdateDialog.checkAndShow(context),
                  color: AppColors.primary1,
                  child: const Text('UPDATE NOW'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
