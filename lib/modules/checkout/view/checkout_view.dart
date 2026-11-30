import '../../../shared/style/workspace_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/demo/demo_account_store.dart';
import '../../../shared/style/app_colors.dart';
import '../../../shared/style/app_text_style.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../cart/controller/cart_controller.dart';
import '../../payment/view/available_payment_methods_view.dart';
import '../controller/checkout_controller.dart';

/// Checkout screen for address, payment, and review steps.
///
/// This page manages the multi-step purchase flow and keeps the order details,
/// validation, and bottom action button synchronized with the controller state.
class CheckoutView extends GetView<CheckoutController> {
  const CheckoutView({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;

    return Scaffold(
      // The checkout bar is kept separate from the product browsing header so
      // the purchase flow stays clear and focused on the active step.
      backgroundColor: WorkspacePalette.canvas(context, AppColors.white),
      appBar: isMobile
          ? const PremiumAppBar(
              title: 'Checkout',
              showBackButton: true,
              showBrandLogo: true,
              showSearchField: false,
              showSearchIconButton: true,
              showNotificationButton: false,
              showCartButton: false,
              showMenuButton: true,
              showProfileMenu: false,
            )
          : const PremiumAppBar(
              title: 'Checkout',
              showBackButton: true,
              showBrandLogo: true,
              showSearchField: true,
              showSearchIconButton: true,
              showNotificationButton: true,
              showCartButton: true,
              showMenuButton: true,
              showProfileMenu: true,
            ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Align(
          alignment: Alignment.centerRight,
          heightFactor: 1,
          child: Obx(() {
            final step = controller.activeStep.value;
            final busy = controller.busy.value;
            return SizedBox(
              width: step > 0 ? 360 : 200,
              height: 56,
              child: Row(
                children: [
                  if (step > 0) ...[
                    Expanded(
                      child: SizedBox.expand(
                        child: OutlinedButton.icon(
                          onPressed: busy ? null : controller.goToPreviousStep,
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Back'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: SizedBox.expand(
                      child: FilledButton(
                        onPressed: busy
                            ? null
                            : step == 3
                                ? controller.initiatePayment
                                : controller.continueToNextStep,
                        child: Text(busy
                            ? 'Please wait'
                            : step == 3
                                ? 'Place order'
                                : 'Continue'),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = ResponsiveUtil.horizontalPadding(context);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                16,
                horizontalPadding,
                16,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 960,
                  ),
                  child: Obx(
                    () => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// STEP INDICATOR
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: WorkspacePalette.surface(
                                context, AppColors.white),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.black.withValues(alpha: 0.06),
                                blurRadius: 12,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                [
                                  'Address',
                                  'Payment',
                                  'Review',
                                  'Pay'
                                ][controller.activeStep.value],
                                style: const TextStyle(
                                  color: AppColors.primary1,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'STEP ${controller.activeStep.value + 1} OF 4',
                                style: TextStyle(
                                  color: WorkspacePalette.muted(
                                      context, AppColors.black2),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: List.generate(
                                  4,
                                  (index) => Expanded(
                                    child: Container(
                                      height: 4,
                                      margin: EdgeInsets.only(
                                          right: index == 3 ? 0 : 6),
                                      decoration: BoxDecoration(
                                        color:
                                            index <= controller.activeStep.value
                                                ? AppColors.primary1
                                                : WorkspacePalette.field(
                                                    context, AppColors.white2),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        if (controller.activeStep.value == 0) ...[
                          /// ADDRESS HEADER
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Delivery Address',
                                      style:
                                          AppTextStyle.fs12Black600().copyWith(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Choose where to deliver',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: WorkspacePalette.muted(
                                            context, AppColors.muteIconColor),
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.primary2
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: TextButton.icon(
                                    onPressed: () {
                                      Get.toNamed('/addNewAddress');
                                    },
                                    icon: const Icon(
                                      Icons.add,
                                      size: 18,
                                      color: AppColors.primary2,
                                    ),
                                    label: const Text(
                                      'Add New',
                                      style:
                                          TextStyle(color: AppColors.primary2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          /// ADDRESS LIST
                          RadioGroup<String>(
                            groupValue: controller.selectedAddressId.value,
                            onChanged: (value) {
                              if (value != null) {
                                controller.selectedAddressId.value = value;
                              }
                            },
                            child: Column(
                              children: controller.addresses.map((address) {
                                final addressId =
                                    address['id'] as String? ?? '';
                                final isSelected =
                                    controller.selectedAddressId.value ==
                                        addressId;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  decoration: BoxDecoration(
                                    color: WorkspacePalette.surface(
                                        context, AppColors.white),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primary2
                                          : AppColors.white2,
                                      width: isSelected ? 2 : 1.5,
                                    ),
                                    boxShadow: isSelected
                                        ? [
                                            BoxShadow(
                                              color:
                                                  AppColors.primary2.withValues(
                                                alpha: 0.15,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ]
                                        : [
                                            BoxShadow(
                                              color: AppColors.black.withValues(
                                                alpha: 0.04,
                                              ),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                  ),
                                  child: RadioListTile<String>(
                                    value: addressId,
                                    activeColor: AppColors.primary2,
                                    title: Text(
                                      address['type'] ?? address['name'] ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(
                                        DemoAccountStore.formatAddress(address),
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: WorkspacePalette.muted(
                                              context, AppColors.black2),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),

                          const SizedBox(height: 8),
                          CheckboxListTile(
                            value:
                                controller.useDeliveryAddressForBilling.value,
                            onChanged: (value) => controller
                                .useDeliveryAddressForBilling
                                .value = value ?? true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: AppColors.primary1,
                            title: const Text(
                              'Billing address same as delivery address',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ),
                          if (!controller
                              .useDeliveryAddressForBilling.value) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'Select billing address',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                            const SizedBox(height: 10),
                            RadioGroup<String>(
                              groupValue:
                                  controller.selectedBillingAddressId.value,
                              onChanged: (value) {
                                if (value != null) {
                                  controller.selectedBillingAddressId.value =
                                      value;
                                }
                              },
                              child: Column(
                                children: controller.addresses.map((address) {
                                  final addressId =
                                      address['id'] as String? ?? '';
                                  return RadioListTile<String>(
                                    value: addressId,
                                    activeColor: AppColors.primary1,
                                    title: Text(
                                      address['type'] ?? address['name'] ?? '',
                                    ),
                                    subtitle: Text(
                                      DemoAccountStore.formatAddress(address),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],

                          const SizedBox(height: 26),

                          /// COUPON
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: WorkspacePalette.surface(
                                  context, AppColors.white),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color:
                                    AppColors.success.withValues(alpha: 0.12),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.success.withValues(alpha: 0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.success
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.local_offer_rounded,
                                    color: AppColors.success,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Apply Coupon',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Save more with discount code',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.greyLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.success
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: TextButton(
                                    onPressed: () {
                                      Get.toNamed('/coupons');
                                    },
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    child: Text(
                                      'Select',
                                      style: TextStyle(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          /// ORDER SUMMARY
                          Text(
                            'Order Summary',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: WorkspacePalette.text(
                                  context, AppColors.blackHeading),
                            ),
                          ),

                          const SizedBox(height: 12),

                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: WorkspacePalette.surface(
                                  context, AppColors.white),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.black.withValues(alpha: 0.06),
                                  blurRadius: 12,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                _summaryRow(
                                  'Subtotal',
                                  '₹${CartController.ensureInitialized().subtotal.toStringAsFixed(2)}',
                                ),
                                if (CartController.ensureInitialized()
                                        .couponDiscount >
                                    0) ...[
                                  const SizedBox(height: 14),
                                  _summaryRow(
                                    'Coupon savings',
                                    '-₹${CartController.ensureInitialized().couponDiscount.toStringAsFixed(2)}',
                                  ),
                                ],
                                const SizedBox(height: 14),
                                _summaryRow(
                                  'Shipping',
                                  '₹${CartController.ensureInitialized().shippingCharge.toStringAsFixed(2)}',
                                ),
                                const SizedBox(height: 14),
                                _summaryRow(
                                  'Tax (18%)',
                                  '₹${CartController.ensureInitialized().tax.toStringAsFixed(2)}',
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  child: Container(
                                    height: 1,
                                    color: WorkspacePalette.field(
                                        context, AppColors.white2),
                                  ),
                                ),
                                _summaryRow(
                                  'Total',
                                  '₹${CartController.ensureInitialized().total.toStringAsFixed(2)}',
                                  isTotal: true,
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (controller.activeStep.value == 1)
                          _buildPaymentStage(context),
                        if (controller.activeStep.value == 2)
                          _buildReviewStage(context),
                        if (controller.activeStep.value == 3)
                          _buildDirectPaymentStage(context),

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPaymentStage(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _stagePanel(
      context,
      title: 'Payment method',
      subtitle: 'Choose how you would like to pay.',
      child: Column(
        children: [
          RadioGroup<String>(
            groupValue: controller.selectedPaymentMethod.value,
            onChanged: (value) {
              if (value != null) {
                controller.selectedPaymentMethod.value = value;
              }
            },
            child: Column(
              children: controller.paymentMethods.map((method) {
                final id = method['id']!;
                final selected = controller.selectedPaymentMethod.value == id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? colors.primaryContainer.withValues(alpha: .28)
                        : colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? colors.primary : colors.outlineVariant,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: RadioListTile<String>(
                    value: id,
                    activeColor: AppColors.primary1,
                    title: Text(
                      id != 'COD' && controller.razorpayTestMode.value
                          ? '${method['name']} · Test mode'
                          : method['name']!,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text([
                      switch (id) {
                        'COD' => 'Pay when your order arrives.',
                        'UPI' => controller.savedUpiId.value.isEmpty
                            ? 'Approve the payment in your UPI app.'
                            : 'Saved UPI reference: ${controller.savedUpiId.value}',
                        'CREDIT_CARD' ||
                        'DEBIT_CARD' =>
                          'Choose or enter your card in Razorpay Checkout.',
                        _ => 'More payment options in Razorpay Checkout.',
                      },
                      if (controller.savedDefault.value == id) 'Saved default',
                    ].join(' · ')),
                    secondary: Icon(_paymentIcon(method['icon']!)),
                    selected: selected,
                  ),
                );
              }).toList(),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: controller.savingDefault.value ||
                        controller.savedDefault.value ==
                            controller.selectedPaymentMethod.value
                    ? null
                    : controller.setDefaultPayment,
                child: Text(controller.savingDefault.value
                    ? 'Saving…'
                    : 'Set selected as default'),
              ),
              TextButton(
                onPressed: () async {
                  await Get.toNamed('/paymentMethods');
                  if (context.mounted) {
                    await controller.refreshPaymentMethods(useDefault: true);
                  }
                },
                child: const Text('Manage payment methods'),
              ),
              TextButton(
                onPressed: () => showPaymentGuidelines(context),
                child: const Text('Payment guidelines'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Map<String, dynamic>? get _deliveryAddress =>
      controller.addresses.firstWhereOrNull(
          (address) => address['id'] == controller.selectedAddressId.value);

  Map<String, dynamic>? get _billingAddress =>
      controller.useDeliveryAddressForBilling.value
          ? _deliveryAddress
          : controller.addresses.firstWhereOrNull((address) =>
              address['id'] == controller.selectedBillingAddressId.value);

  void _editStep(int step) {
    if (!controller.busy.value) controller.activeStep.value = step;
  }

  Widget _buildReviewStage(BuildContext context) {
    final cart = CartController.ensureInitialized();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stagePanel(
          context,
          title: 'Review your order',
          subtitle:
              '${cart.itemCount} ${cart.itemCount == 1 ? 'item' : 'items'}',
          child: Column(
            children: [
              for (final item in cart.cartItems)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _productThumbnail(context, item.product.image),
                  title: Text(item.product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text([
                    if (item.selectedSize.isNotEmpty) item.selectedSize,
                    'Qty ${item.quantity}',
                  ].join(' · ')),
                  trailing: Text('₹${item.subtotal.toStringAsFixed(2)}'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _stagePanel(
          context,
          title: 'Delivery and billing',
          action: TextButton(
              onPressed: () => _editStep(0),
              child: const Text('Edit addresses')),
          child: Column(
            children: [
              _reviewAddress(context, Icons.local_shipping_outlined,
                  'Delivery address', _deliveryAddress),
              const Divider(height: 28),
              _reviewAddress(context, Icons.receipt_long_outlined,
                  'Billing address', _billingAddress),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _stagePanel(
          context,
          title: 'Order total',
          child: Column(
            children: [
              _summaryRow('Payment method', _selectedPaymentName()),
              const Divider(height: 28),
              _orderTotals(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _productThumbnail(BuildContext context, String image) {
    final colors = Theme.of(context).colorScheme;
    const fallback = Center(child: Icon(Icons.shopping_bag_outlined, size: 21));
    return Container(
      width: 48,
      height: 48,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: image.isEmpty
          ? fallback
          : Image.network(image,
              fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
    );
  }

  Widget _buildDirectPaymentStage(BuildContext context) {
    final online = controller.paysOnline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stagePanel(
          context,
          title: 'Ready to place your order',
          subtitle: online
              ? 'Place your order to open Razorpay and complete payment.'
              : 'Pay the total amount when your order arrives.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    Icon(online ? Icons.lock_outline : Icons.payments_outlined),
                title: Text(_selectedPaymentName(),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                trailing: TextButton(
                  onPressed: () => _editStep(1),
                  child: const Text('Change'),
                ),
              ),
              if (online)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(controller.razorpayTestMode.value
                      ? 'Use test payment details in Razorpay. No real payment is collected in test mode.'
                      : 'If you close Razorpay, you can reopen payment from your order confirmation.'),
                ),
              const Divider(height: 24),
              _orderTotals(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _stagePanel(
          context,
          title: 'Delivering to',
          action: TextButton(
              onPressed: () => _editStep(0), child: const Text('Edit address')),
          child: _reviewAddress(context, Icons.location_on_outlined,
              'Delivery address', _deliveryAddress),
        ),
      ],
    );
  }

  Widget _orderTotals() {
    final cart = CartController.ensureInitialized();
    return Column(
      children: [
        _summaryRow('Subtotal', '₹${cart.subtotal.toStringAsFixed(2)}'),
        const SizedBox(height: 8),
        if (cart.couponDiscount > 0) ...[
          _summaryRow(
              'Coupon savings', '-₹${cart.couponDiscount.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
        ],
        _summaryRow('Tax', '₹${cart.tax.toStringAsFixed(2)}'),
        const SizedBox(height: 8),
        _summaryRow('Shipping', '₹${cart.shippingCharge.toStringAsFixed(2)}'),
        const Divider(height: 26),
        _summaryRow('Total payable', '₹${cart.total.toStringAsFixed(2)}',
            isTotal: true),
      ],
    );
  }

  Widget _stagePanel(
    BuildContext context, {
    required String title,
    String? subtitle,
    Widget? action,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w800))),
              if (action != null) action,
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(subtitle,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _reviewAddress(BuildContext context, IconData icon, String title,
      Map<String, dynamic>? address) {
    final details = address == null
        ? 'No address selected'
        : [address['name'], DemoAccountStore.formatAddress(address)]
            .whereType<String>()
            .where((part) => part.trim().isNotEmpty)
            .join(', ');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(details),
    );
  }

  String _selectedPaymentName() {
    final payment = controller.paymentMethods.isEmpty
        ? null
        : controller.paymentMethods.firstWhereOrNull(
            (method) => method['id'] == controller.selectedPaymentMethod.value,
          );

    final name = payment?['name'] ?? 'Payment';
    return controller.paysOnline && controller.razorpayTestMode.value
        ? '$name · Test mode'
        : name;
  }

  IconData _paymentIcon(String icon) {
    switch (icon) {
      case 'upi':
        return Icons.qr_code_rounded;
      case 'credit_card':
        return Icons.credit_card_rounded;
      case 'phone_android':
        return Icons.phone_android_rounded;
      case 'account_balance_wallet':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.payment_rounded;
    }
  }

  Widget _summaryRow(
    String title,
    String value, {
    bool isTotal = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: isTotal ? 15 : 14,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            color: isTotal ? AppColors.blackHeading : AppColors.black2,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
              fontSize: isTotal ? 18 : 14,
            ),
          ),
        ),
      ],
    );
  }
}
