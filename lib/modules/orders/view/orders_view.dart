import '../../../shared/style/workspace_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/style/app_colors.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../shared/widgets/premium_bottom_bar.dart';
import '../../../storefront/store_api.dart';
import '../controller/orders_controller.dart';

class OrdersView extends GetView<OrdersController> {
  const OrdersView({super.key});

  static const filters = ['All', 'In progress', 'Delivered', 'Cancelled'];

  bool _matches(Json order, String filter) {
    final status = field(order, 'status').toLowerCase();
    return switch (filter) {
      'In progress' =>
        ['pending', 'shipped', 'confirmed', 'processing'].contains(status),
      'All' => true,
      _ => status == filter.toLowerCase(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 900;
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
        child: Obx(() {
          final orders = controller.orders.toList();
          final selected = controller.selectedStatus.value;
          final visible =
              orders.where((order) => _matches(order, selected)).toList();
          final loading = controller.loading.value;
          final error = controller.error.value;
          return LayoutBuilder(builder: (context, constraints) {
            final columns = constraints.maxWidth >= 840 ? 2 : 1;
            return RefreshIndicator(
              onRefresh: controller.refreshOrders,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 24),
                itemCount: 2 + (visible.length / columns).ceil(),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF311D28), Color(0xFF722834)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('My Orders',
                                    style: TextStyle(
                                        fontSize: 24,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800)),
                                SizedBox(height: 4),
                                Text('Track purchases and view invoices.',
                                    style: TextStyle(color: Color(0xFFF5DFE5))),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Refresh orders',
                            onPressed:
                                loading ? null : controller.refreshOrders,
                            color: Colors.white,
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                    );
                  }
                  if (index == 1) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final filter in filters)
                                ChoiceChip(
                                  label: Text(
                                      '$filter (${orders.where((order) => _matches(order, filter)).length})'),
                                  selected: selected == filter,
                                  onSelected: (_) =>
                                      controller.selectStatus(filter),
                                ),
                            ],
                          ),
                          if (loading)
                            const LinearProgressIndicator(minHeight: 2),
                          if (error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(error,
                                  style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error)),
                            ),
                          if (!loading && visible.isEmpty)
                            _EmptyOrders(
                              message: orders.isEmpty
                                  ? 'No orders yet'
                                  : 'No orders in this filter',
                              action: orders.isEmpty
                                  ? 'Browse products'
                                  : 'Show all orders',
                              onPressed: orders.isEmpty
                                  ? () => Get.offAllNamed('/home')
                                  : () => controller.selectStatus('All'),
                            ),
                        ],
                      ),
                    );
                  }
                  final first = (index - 2) * columns;
                  if (columns == 1) {
                    return _OrderCard(
                        order: visible[first], controller: controller);
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: _OrderCard(
                              order: visible[first], controller: controller)),
                      const SizedBox(width: 14),
                      Expanded(
                          child: first + 1 < visible.length
                              ? _OrderCard(
                                  order: visible[first + 1],
                                  controller: controller)
                              : const SizedBox.shrink()),
                    ],
                  );
                },
              ),
            );
          });
        }),
      ),
      bottomNavigationBar: compact
          ? PremiumBottomBar(
              selectedIndex: 2,
              onTap: (index) =>
                  Get.offAllNamed(['/home', '/cart', '/profile'][index]),
              items: [
                BottomBarItem(icon: Icons.home_filled, label: 'Home'),
                BottomBarItem(icon: Icons.shopping_cart, label: 'Cart'),
                BottomBarItem(icon: Icons.person, label: 'Profile'),
              ],
            )
          : null,
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders(
      {required this.message, required this.action, required this.onPressed});

  final String message;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(top: 16),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              children: [
                const Icon(Icons.receipt_long_outlined, size: 30),
                const SizedBox(height: 10),
                Text(message, style: Theme.of(context).textTheme.titleMedium),
                TextButton(onPressed: onPressed, child: Text(action)),
              ],
            ),
          ),
        ),
      );
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.controller});

  final Json order;
  final OrdersController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final id = field(order, 'id');
    final status = field(order, 'status');
    final statusColor = switch (status.toLowerCase()) {
      'delivered' => AppColors.success,
      'cancelled' || 'returned' => AppColors.error,
      'shipped' => AppColors.info,
      _ => AppColors.warning,
    };
    final items = records(order['lines']);
    final date = DateTime.tryParse(field(order, 'date'));
    final count = integer(order['itemCount']);
    final money = double.tryParse(field(order, 'total'));
    final replacement = object(order['replacementFor']);
    final tracking = [
      (
        'Order placed',
        DateTime.tryParse(field(order, 'createdAt'))?.toLocal() ?? date
      ),
      (
        'Shipped',
        DateTime.tryParse(field(object(order['shipment']), 'recordedAt'))
            ?.toLocal()
      ),
      ('Delivered', DateTime.tryParse(field(order, 'deliveredAt'))?.toLocal()),
    ];
    return Card(
      color: WorkspacePalette.surface(context, Colors.white),
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
            color: WorkspacePalette.outline(context, Color(0xFFE6E8EF))),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 7,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text('Order #$id',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
                if (status.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(status,
                        style: TextStyle(
                            color: statusColor, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
            if (replacement.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Replacement · New order #$id',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('Replacement ID: ${field(replacement, 'reference')}'),
              if (field(replacement, 'originalOrderNumber').isNotEmpty)
                Text(
                    'Original order: ${field(replacement, 'originalOrderNumber')}'),
            ],
            if (date != null)
              Text(MaterialLocalizations.of(context).formatMediumDate(date),
                  style: theme.textTheme.bodySmall),
            const Divider(height: 22),
            if (items.isNotEmpty)
              Text(field(items.first, 'name'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall),
            if (count > 0)
              Text('$count ${count == 1 ? 'item' : 'items'}',
                  style: theme.textTheme.bodySmall),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (money != null)
                  Text('₹${money.toStringAsFixed(2)}',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                FilledButton.tonalIcon(
                  onPressed:
                      id.isEmpty ? null : () => controller.viewOrderDetails(id),
                  icon: const Icon(Icons.receipt_long_outlined, size: 17),
                  label: const Text('Track & details'),
                ),
              ],
            ),
            if (tracking.any((step) => step.$2 != null))
              ExpansionTile(
                title: const Text('Tracking timeline'),
                leading: const Icon(Icons.timeline_rounded, size: 19),
                tilePadding: EdgeInsets.zero,
                children: [
                  for (final (label, time) in tracking)
                    if (time != null)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading:
                            const Icon(Icons.check_circle_outline, size: 17),
                        title: Text(label),
                        subtitle: Text(MaterialLocalizations.of(context)
                            .formatMediumDate(time)),
                      ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
