import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../shared/style/app_colors.dart';
import '../../../shared/style/workspace_palette.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../storefront/store_api.dart';
import '../controller/special_offers_controller.dart';

class SpecialOffersView extends GetView<SpecialOffersController> {
  const SpecialOffersView({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final coupons = controller.coupons;
    return Scaffold(
      backgroundColor:
          WorkspacePalette.canvas(context, const Color(0xFFF7F8FA)),
      appBar: PremiumAppBar(
        title: 'Offers',
        showBackButton: true,
        showSearchField: wide,
        showSearchIconButton: true,
        showCartButton: true,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveContent(
          addHorizontalPadding: true,
          child: RefreshIndicator(
            onRefresh: coupons.refreshOffers,
            child: Obx(() {
              final loading = coupons.loadingOffers.value;
              final error = coupons.offersError.value;
              final offers = coupons.coupons
                  .where((offer) => !coupons.isExpired(offer))
                  .toList();
              final applied = coupons.appliedCouponCode.value;
              if (loading && offers.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: WorkspacePalette.surfaceShadows(context),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.local_offer_outlined,
                            color: Colors.white, size: 30),
                        const SizedBox(height: 10),
                        Text('Offers & savings',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        const Text(
                            'Apply a coupon to eligible items in your cart.',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (error != null || offers.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: WorkspacePalette.panel(context, radius: 18),
                      child: Column(
                        children: [
                          Text(error ?? 'No active offers right now.',
                              textAlign: TextAlign.center),
                          if (error != null)
                            TextButton(
                              onPressed: coupons.refreshOffers,
                              child: const Text('Try again'),
                            ),
                        ],
                      ),
                    ),
                  LayoutBuilder(builder: (context, constraints) {
                    const gap = 12.0;
                    final columns = constraints.maxWidth >= 660 ? 2 : 1;
                    final width =
                        (constraints.maxWidth - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final offer in offers)
                          SizedBox(
                            width: width,
                            child: _OfferCard(
                              offer: offer,
                              applied: field(offer, 'code') == applied,
                              terms: coupons.getTerms(field(offer, 'code')),
                              onRemove: coupons.removeCoupon,
                              onApply: () =>
                                  controller.claimOffer(field(offer, 'code')),
                            ),
                          ),
                      ],
                    );
                  }),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.applied,
    required this.onApply,
    required this.onRemove,
    required this.terms,
  });

  final Json offer;
  final bool applied;
  final VoidCallback onApply;
  final VoidCallback onRemove;
  final String terms;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final code = field(offer, 'code');
    final expires = offer['expiryDate'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: WorkspacePalette.panel(context, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(field(offer, 'discount'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              )),
          const SizedBox(height: 4),
          Text(field(offer, 'title'), style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (field(offer, 'unlock').isNotEmpty) Text(field(offer, 'unlock')),
          if (expires is DateTime)
            Text(
                'Ends ${MaterialLocalizations.of(context).formatMediumDate(expires.toLocal())}'),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Coupon code copied.')),
                  );
                },
                icon: const Icon(Icons.copy_outlined, size: 17),
                label: Text(code),
              ),
              FilledButton(
                onPressed: applied ? () => Get.toNamed('/cart') : onApply,
                child: Text(applied ? 'View cart' : 'Apply offer'),
              ),
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (dialog) => AlertDialog(
                    title: Text('$code terms'),
                    content: SingleChildScrollView(child: Text(terms)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
                child: const Text('View terms'),
              ),
              if (applied)
                TextButton(
                  onPressed: onRemove,
                  child: const Text('Remove'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
