import '../../../shared/style/workspace_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../shared/style/app_colors.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../controller/sub_categories_controller.dart';

class SubCategoriesView extends GetView<SubCategoriesController> {
  const SubCategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileLayout = screenWidth < 700;
    return Scaffold(
      backgroundColor: WorkspacePalette.canvas(context, AppColors.white),
      appBar: isMobileLayout
          ? const PremiumAppBar(
              title: 'Profile',
              showBackButton: true,
              isSearchPageStyle: false,
              showBrandLogo: true,
              showSearchField: false,
              showSearchIconButton: true,
              showNotificationButton: false,
              showCartButton: false,
              showMenuButton: true,
              showProfileMenu: false,
            )
          : const PremiumAppBar(
              title: 'Profile',
              showBackButton: true,
              isSearchPageStyle: false,
              showBrandLogo: true,
              showSearchField: true,
              showSearchIconButton: true,
              showNotificationButton: true,
              showCartButton: true,
              showMenuButton: true,
              showProfileMenu: true,
            ),
      body: ResponsiveContent(
        addHorizontalPadding: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 1180
                ? 5
                : width >= 900
                    ? 4
                    : width >= 680
                        ? 3
                        : 2;
            final ratio = width >= 900 ? 0.86 : 0.8;

            return Obx(
              () => GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: ratio,
                ),
                itemCount: controller.subcategories.length,
                itemBuilder: (context, index) {
                  final item = controller.subcategories[index];
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () =>
                        controller.viewSubCategory(item['id'] as String),
                    child: Container(
                      decoration: BoxDecoration(
                        color: WorkspacePalette.surface(context, Colors.white),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFEDEDED)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x12000000),
                            blurRadius: 12,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.network(
                                  item['image'] as String,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: WorkspacePalette.surface(
                                        context, const Color(0xFFF3F3F3)),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: WorkspacePalette.muted(
                                          context, Color(0xFF9A9A9A)),
                                      size: 26,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              item['name'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: WorkspacePalette.text(
                                    context, Color(0xFF202020)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
