import '../../../shared/style/workspace_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/style/app_colors.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../controller/support_controller.dart';
import 'contact_us_form.dart';

class SupportView extends StatefulWidget {
  const SupportView({super.key});

  @override
  State<SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends State<SupportView>
    with SingleTickerProviderStateMixin {
  final SupportController controller = Get.find<SupportController>();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: 1);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      controller.setSelectedTab(_tabController.index);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileLayout = screenWidth < 700;
    return Scaffold(
      backgroundColor:
          WorkspacePalette.canvas(context, const Color(0xFFF7F8FA)),
      appBar: isMobileLayout
          ? const PremiumAppBar(
              title: 'Support',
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
              title: 'Support',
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
      body: SafeArea(
        child: ResponsiveContent(
          addHorizontalPadding: true,
          child: Column(
            children: [
              const SizedBox(height: 12),
              TabBar(
                controller: _tabController,
                indicator: const _RoundedTabIndicator(
                  color: AppColors.primary1,
                  width: 32,
                  thickness: 3,
                ),
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: AppColors.primary1,
                unselectedLabelColor: AppColors.muteIconColor,
                labelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                tabs: const [
                  Tab(text: 'FAQ'),
                  Tab(text: 'Contact Us'),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildFaqList(),
                    const ContactUsForm(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFaqList() {
    return Obx(() {
      final query = controller.searchText.value.trim().toLowerCase();
      final matches = controller.faqItems
          .where((item) => '${item['question']} ${item['answer']}'
              .toLowerCase()
              .contains(query))
          .toList();
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: matches.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: TextFormField(
                initialValue: controller.searchText.value,
                onChanged: controller.updateSearch,
                decoration: const InputDecoration(
                  labelText: 'Search FAQs',
                  prefixIcon: Icon(Icons.search_rounded),
                  border: OutlineInputBorder(),
                ),
              ),
            );
          }
          final item = matches[index - 1];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: WorkspacePalette.surface(context, AppColors.white),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.white2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 14),
              title: Text(
                item['question'] as String,
                style: TextStyle(
                  color: WorkspacePalette.text(context, AppColors.black1),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              children: [
                Text(
                  item['answer'] as String,
                  style: TextStyle(
                    color: WorkspacePalette.muted(
                        context, AppColors.muteIconColor),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          );
        },
      );
    });
  }
}

class _RoundedTabIndicator extends Decoration {
  const _RoundedTabIndicator({
    required this.color,
    required this.width,
    required this.thickness,
  });

  final Color color;
  final double width;
  final double thickness;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return _RoundedTabIndicatorPainter(
      color: color,
      width: width,
      thickness: thickness,
    );
  }
}

class _RoundedTabIndicatorPainter extends BoxPainter {
  _RoundedTabIndicatorPainter({
    required this.color,
    required this.width,
    required this.thickness,
  });

  final Color color;
  final double width;
  final double thickness;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final rect = Offset(
          offset.dx + (configuration.size!.width - width) / 2,
          offset.dy + configuration.size!.height - thickness,
        ) &
        Size(width, thickness);

    final rRect = RRect.fromRectAndRadius(rect, Radius.circular(thickness));
    final paint = Paint()..color = color;
    canvas.drawRRect(rRect, paint);
  }
}
