import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../modules/app/controller/drawer_navigation_controller.dart';
import '../style/app_colors.dart';

class CommonAppDrawer extends StatelessWidget {
  const CommonAppDrawer({super.key, this.panelMode = false});

  final bool panelMode;
  static final _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final navigation = DrawerNavigationController.ensureInitialized();
    const text = Color(0xFFF5F5FC);
    const muted = Color(0xFFB8BED6);
    const panel = Color(0xFF11132E);
    const border = Color(0x26FFFFFF);
    final width = math.min(340.0, MediaQuery.sizeOf(context).width * .86);
    final content = SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 16),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Image.asset('assets/logo/logo-400x180.png',
                        width: 104,
                        height: 40,
                        fit: BoxFit.contain,
                        semanticLabel: 'Bhabsa'),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Close navigation',
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0x14FFFFFF),
                    foregroundColor: text,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: border),
          Expanded(
            child: Obx(() => ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  children: [
                    for (final section in navigation.sections.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                        child: Text(section.key,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                    color: muted, fontWeight: FontWeight.w700)),
                      ),
                      for (final item in section.value)
                        ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          selected: navigation.isSelected(item.route),
                          textColor: text,
                          iconColor: muted,
                          selectedTileColor: const Color(0xFF573048),
                          selectedColor: AppColors.white,
                          trailing: navigation.isSelected(item.route)
                              ? const Icon(Icons.chevron_right, size: 18)
                              : null,
                          leading: Icon(item.icon, size: 20),
                          title: Text(item.label),
                          onTap: () => navigation.open(context, item.route),
                        ),
                    ],
                  ],
                )),
          ),
          const Divider(height: 1, color: border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: FutureBuilder<PackageInfo>(
              future: _packageInfo,
              builder: (context, snapshot) {
                final version = snapshot.data?.version;
                if (version == null || version.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Text(
                  'Version $version',
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: muted),
                );
              },
            ),
          ),
        ],
      ),
    );
    final background = Ink(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [AppColors.primary2, AppColors.primary1],
        ),
      ),
      child: content,
    );
    if (panelMode) {
      return Material(
        color: panel,
        child: SizedBox(width: width, child: background),
      );
    }
    return Drawer(
      width: width,
      backgroundColor: panel,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      child: background,
    );
  }
}
