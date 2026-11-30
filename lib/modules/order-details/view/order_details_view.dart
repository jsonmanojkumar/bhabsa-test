import '../../returns/view/request_return_dialog.dart';
import '../../orders/services/order_receipt.dart';
import '../../../storefront/store_api.dart' show object;
import '../../../shared/style/workspace_palette.dart';
import '../../../storefront/legacy_api.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../modules/cart/controller/cart_controller.dart';
import '../../../shared/demo/demo_account_store.dart';
import '../../../shared/style/app_colors.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/common_input_field.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../shared/widgets/premium_bottom_bar.dart';

class OrderDetailsView extends StatefulWidget {
  const OrderDetailsView({super.key});

  @override
  State<OrderDetailsView> createState() => _OrderDetailsViewState();
}

class _OrderDetailsViewState extends State<OrderDetailsView> {
  int _rating = 0;
  String? _reviewItemId;
  bool _cancelling = false;
  late final String _orderId =
      Get.parameters['id'] ?? Get.arguments?.toString() ?? '';

  bool get _canCancel =>
      _selectedOrder['status'] == 'Pending' &&
      _selectedOrder['paymentStatus'] != 'Paid' &&
      !_cancelling;

  Future<void> _cancelOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Cancel order?'),
        content:
            const Text('The items in this order will no longer be shipped.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Keep order')),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Cancel order')),
        ],
      ),
    );
    if (!mounted || confirmed != true || !_canCancel) return;
    setState(() => _cancelling = true);
    try {
      final result = object(await customerApi.request(
          '/orders/$_orderId/cancel',
          method: 'PATCH',
          authenticated: true));
      final index =
          DemoAccountStore.orders.indexWhere((row) => row['id'] == _orderId);
      if (index >= 0) DemoAccountStore.orders[index] = customerOrder(result);
      if (mounted) {
        Get.snackbar('Order cancelled', 'The order status has been updated.');
      }
    } catch (error) {
      if (mounted) Get.snackbar('Unable to cancel order', error.toString());
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  final TextEditingController _reviewController = TextEditingController();
  final List<XFile> _reviewImages = [];
  bool _isSubmitting = false;
  static const int _maxImages = 5;

  @override
  void initState() {
    super.initState();
    DemoAccountStore.loadOrder(_orderId).then((_) {
      if (mounted) setState(() {});
    }).catchError((Object error) {
      if (mounted) Get.snackbar('Unable to load order', error.toString());
    });
  }

  Map<String, dynamic> get _selectedOrder {
    final orderId = _orderId;
    return DemoAccountStore.orders.firstWhere(
      (order) => order['id'] == orderId,
      orElse: () => {},
    );
  }

  double _toDouble(dynamic value, {double fallback = 0}) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  int _toInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  String _stringValue(dynamic value, {String fallback = ''}) =>
      value == null ? fallback : value.toString();

  List<Map<String, dynamic>> get _products {
    final lines = _selectedOrder['lines'];
    if (lines is List) {
      return lines.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    return const <Map<String, dynamic>>[];
  }

  void _reorder() {
    final cart = CartController.ensureInitialized();
    for (var index = 0; index < _products.length; index++) {
      final line = _products[index];
      final price = _toDouble(line['price']);
      cart.addMapProductToCart(
        {
          ...line,
          'id': line['id'] ?? '${_selectedOrder['id']}-$index',
          'originalPrice': line['originalPrice'] ?? price,
          'category': line['category'] ?? 'Reorder',
          'stock': 50,
        },
        quantity: _toInt(line['qty'], fallback: 1),
      );
    }
    Get.toNamed('/cart');
  }

  Future<void> _shareInvoice() async {
    if (_selectedOrder.isEmpty) return;
    try {
      await shareOrderReceipt(_selectedOrder, asPdf: true);
    } catch (error) {
      if (mounted) Get.snackbar('Unable to share receipt', error.toString());
    }
  }

  bool _requestingReturn = false;

  Future<void> _requestReturn() async {
    if (_requestingReturn) return;
    setState(() => _requestingReturn = true);
    try {
      final submitted = await requestReturnForOrder(context, _selectedOrder);
      if (mounted && submitted) {
        Get.toNamed('/returnStatus', parameters: {'id': _orderId});
      }
    } catch (error) {
      if (mounted) Get.snackbar('Unable to request return', error.toString());
    } finally {
      if (mounted) setState(() => _requestingReturn = false);
    }
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_reviewImages.length >= _maxImages) {
      Get.snackbar(
        'Limit Reached',
        'You can add up to $_maxImages photos',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
      return;
    }
    try {
      final picker = ImagePicker();
      final images = await picker.pickMultiImage();
      if (images.isNotEmpty) {
        final remaining = _maxImages - _reviewImages.length;
        setState(() => _reviewImages.addAll(images.take(remaining)));
      }
    } catch (_) {}
  }

  void _removeImage(int index) => setState(() => _reviewImages.removeAt(index));

  Future<void> _submitReview() async {
    if (_rating == 0) {
      Get.snackbar(
        'Rating Required',
        'Please tap a star to rate your experience',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.error,
        colorText: AppColors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.warning_rounded, color: AppColors.white),
      );
      return;
    }
    if (_isSubmitting) return;
    final itemId =
        _reviewItemId ?? _products.singleOrNull?['orderItemId']?.toString();
    if (itemId == null) {
      Get.snackbar('Select a product', 'Choose which product to review.');
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      if (_reviewImages.isEmpty) {
        await customerApi.request('/ratings/review',
            method: 'POST',
            authenticated: true,
            body: {
              'orderItemId': itemId,
              'rating': _rating,
              'description': _reviewController.text.trim(),
            });
      } else {
        final photos = <({Uint8List bytes, String name})>[];
        for (final file in _reviewImages) {
          if (await file.length() > 5 * 1024 * 1024) {
            throw const FormatException('Choose photos up to 5 MB each.');
          }
          photos.add((bytes: await file.readAsBytes(), name: file.name));
        }
        await customerApi.submitPhotoReview(
          itemId: itemId,
          rating: _rating,
          description: _reviewController.text.trim(),
          photos: photos,
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        Get.snackbar('Unable to submit review', error.toString());
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _rating = 0;
      _reviewController.clear();
      _reviewImages.clear();
    });
    Get.snackbar(
      'Review Submitted!',
      'Thank you for your feedback',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.success,
      colorText: AppColors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      icon: const Icon(Icons.check_circle_rounded, color: AppColors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 700;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileLayout = screenWidth < 700;
    return Scaffold(
      backgroundColor: WorkspacePalette.canvas(context, AppColors.white),
      appBar: isMobileLayout
          ? const PremiumAppBar(
              title: 'Order Details',
              showBackButton: true,
              isSearchPageStyle: false,
              showBrandLogo: true,
              showSearchField: false,
              showSearchIconButton: true,
              showNotificationButton: true,
              showCartButton: false,
              showMenuButton: true,
              showProfileMenu: false,
            )
          : const PremiumAppBar(
              title: 'Order Details',
              showBackButton: false,
              isSearchPageStyle: false,
              showBrandLogo: true,
              showSearchField: true,
              showSearchIconButton: true,
              showNotificationButton: true,
              showCartButton: true,
              showMenuButton: true,
              showProfileMenu: true,
            ),
      bottomNavigationBar: isMobile
          ? PremiumBottomBar(
              selectedIndex: 2,
              onTap: (index) {
                switch (index) {
                  case 0:
                    Get.offAllNamed('/home');
                    break;
                  case 1:
                    Get.offAllNamed('/cart');
                    break;
                  case 2:
                    break;
                }
              },
              items: [
                BottomBarItem(icon: Icons.home_filled, label: 'Home'),
                BottomBarItem(icon: Icons.shopping_cart, label: 'Cart'),
                BottomBarItem(icon: Icons.person, label: 'Profile'),
              ],
            )
          : _buildBottomBar(context),
      body: ResponsiveContent(
        addHorizontalPadding: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(2, 16, 2, 32),
          child: Column(
            children: [
              if (_selectedOrder['replacementFor'] is Map)
                _sectionCard(
                  title: 'Replacement order',
                  titleIcon: Icons.swap_horiz_rounded,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText('New order ID: #$_orderId'),
                        SelectableText(
                            'Replacement ID: ${object(_selectedOrder['replacementFor'])['reference'] ?? ''}'),
                        SelectableText(
                            'Original order: ${object(_selectedOrder['replacementFor'])['originalOrderNumber'] ?? ''}'),
                      ]),
                ),
              _buildOrderOverview(),
              if (isMobile && (_canCancel || _cancelling))
                TextButton.icon(
                  onPressed: _canCancel ? _cancelOrder : null,
                  icon: const Icon(Icons.cancel_outlined),
                  label: Text(_cancelling ? 'Cancelling…' : 'Cancel order'),
                ),
              if (_selectedOrder['paymentMethod'] == 'RAZORPAY' &&
                  _selectedOrder['paymentStatus'] != 'Paid' &&
                  _selectedOrder['status'] != 'Cancelled')
                FilledButton(
                  onPressed: () => Get.toNamed('/orderConfirmation',
                      parameters: {'id': _orderId}),
                  child: const Text('Complete payment'),
                ),
              const SizedBox(height: 16),
              if (MediaQuery.sizeOf(context).width >= 900)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        children: [
                          _buildTracking(),
                          const SizedBox(height: 16),
                          _buildProducts(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          _buildAddress(),
                          const SizedBox(height: 16),
                          _buildPayment(),
                          const SizedBox(height: 16),
                          _buildSummary(),
                          const SizedBox(height: 16),
                          _buildActions(),
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                _buildTracking(),
                const SizedBox(height: 16),
                _buildProducts(),
                const SizedBox(height: 16),
                _buildAddress(),
                const SizedBox(height: 16),
                _buildPayment(),
                const SizedBox(height: 16),
                _buildSummary(),
                const SizedBox(height: 16),
                _buildActions(),
              ],
              const SizedBox(height: 16),
              _buildReviewSection(),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: WorkspacePalette.surface(context, AppColors.white),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _cancelling
                  ? null
                  : _canCancel
                      ? _cancelOrder
                      : _reorder,
              icon: Icon(
                  _canCancel ? Icons.cancel_outlined : Icons.refresh_rounded),
              label: Text(_cancelling
                  ? 'Cancelling…'
                  : _canCancel
                      ? 'Cancel order'
                      : 'Reorder'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppColors.buttonRadius)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: AppColors.buttonGradient,
                borderRadius: BorderRadius.circular(AppColors.buttonRadius),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary1.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _shareInvoice,
                icon: const Icon(Icons.download_rounded,
                    color: AppColors.white, size: 18),
                label: const Text('Invoice',
                    style: TextStyle(
                        color: AppColors.white, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppColors.buttonRadius)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderOverview() {
    final order = _selectedOrder;
    final status = _stringValue(order['status'], fallback: 'Processing');
    final statusColor = status == 'Delivered'
        ? AppColors.success
        : status == 'Cancelled' || status == 'Returned'
            ? AppColors.error
            : AppColors.info;
    final orderId = _stringValue(order['id'], fallback: 'Order');
    final date = _stringValue(order['date'], fallback: 'Date unavailable');
    final itemCount = _products.isNotEmpty
        ? _products.length
        : _toInt(order['items'], fallback: 0);
    final total = _toDouble(order['total'] ?? order['amount']);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: WorkspacePalette.surface(context, AppColors.white),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8ECE9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary1.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: AppColors.primary1,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order number',
                      style: TextStyle(
                        color:
                            WorkspacePalette.muted(context, AppColors.black2),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      orderId,
                      style: TextStyle(
                        color: WorkspacePalette.text(context, AppColors.black1),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              Expanded(
                child: _overviewMetric(
                  icon: Icons.shopping_bag_outlined,
                  label: 'Items',
                  value: '$itemCount',
                ),
              ),
              Expanded(
                child: _overviewMetric(
                  icon: Icons.payments_outlined,
                  label: 'Order total',
                  value: '₹${total.toStringAsFixed(2)}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                color: WorkspacePalette.muted(context, AppColors.muteIconColor),
                size: 14,
              ),
              const SizedBox(width: 7),
              Text(
                'Placed on $date',
                style: TextStyle(
                  color: WorkspacePalette.muted(context, AppColors.black2),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewMetric({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary1, size: 17),
        const SizedBox(width: 7),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                    color: WorkspacePalette.muted(context, AppColors.black2),
                    fontSize: 11),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: WorkspacePalette.text(context, AppColors.black1),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData titleIcon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: WorkspacePalette.surface(context, AppColors.white),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary1.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(titleIcon, color: AppColors.primary1, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildTracking() {
    final order = _selectedOrder;
    final status = order['status'];
    final shipment = object(order['shipment']);
    String date(dynamic value) {
      final parsed = DateTime.tryParse(value?.toString() ?? '');
      return parsed == null
          ? ''
          : MaterialLocalizations.of(context)
              .formatMediumDate(parsed.toLocal());
    }

    return _sectionCard(
      title: 'Delivery tracking',
      titleIcon: Icons.local_shipping_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _timelineStep('Order placed', date(order['createdAt']), true),
          if (status == 'Cancelled')
            _timelineStep('Cancelled', date(order['updatedAt']), true,
                isLast: true)
          else ...[
            _timelineStep('Shipped', date(shipment['recordedAt']),
                status == 'Shipped' || status == 'Delivered'),
            if (shipment['trackingNumber'] case final String tracking)
              Padding(
                padding: const EdgeInsets.only(left: 44, bottom: 12),
                child: SelectableText(
                    '${shipment['courier'] ?? 'Tracking'} · $tracking'),
              ),
            _timelineStep(
                'Delivered', date(order['deliveredAt']), status == 'Delivered',
                isLast: true),
          ],
        ],
      ),
    );
  }

  Widget _timelineStep(String title, String date, bool completed,
      {bool isLast = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: completed ? AppColors.success : AppColors.greyLight,
                shape: BoxShape.circle,
                boxShadow: completed
                    ? [
                        BoxShadow(
                          color: AppColors.success.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : null,
              ),
              child: const Icon(Icons.check_rounded,
                  size: 15, color: AppColors.white),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 34,
                margin: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.success.withValues(alpha: 0.5),
                      AppColors.divider
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 2),
                if (date.isNotEmpty)
                  Text(date,
                      style: TextStyle(
                          color:
                              WorkspacePalette.muted(context, AppColors.black2),
                          fontSize: 12)),
                SizedBox(height: isLast ? 0 : 14),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProducts() {
    return _sectionCard(
      title: 'Products in this order',
      titleIcon: Icons.shopping_bag_rounded,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _products.length,
        separatorBuilder: (_, __) => Divider(
            height: 24,
            color: WorkspacePalette.outline(context, Color(0xFFF0F0F0))),
        itemBuilder: (context, index) {
          final product = _products[index];
          final imagePath = _stringValue(product['image']);
          final productName =
              _stringValue(product['name'], fallback: 'Product');
          final qty = _toInt(product['qty'], fallback: 1);
          final price = _toDouble(product['price']);
          return Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: imagePath.isNotEmpty
                    ? (imagePath.startsWith('http')
                        ? Image.network(
                            imagePath,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          )
                        : Image.asset(
                            imagePath,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                          ))
                    : Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color:
                              WorkspacePalette.field(context, AppColors.white1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.image_outlined,
                            color: WorkspacePalette.muted(
                                context, AppColors.muteIconColor)),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(productName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 5),
                    Text('Qty: $qty',
                        style: TextStyle(
                            color: WorkspacePalette.muted(
                                context, AppColors.black2),
                            fontSize: 12)),
                    const SizedBox(height: 6),
                    Text(
                      '\u20b9${price.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: AppColors.primary2,
                          fontWeight: FontWeight.w700,
                          fontSize: 15),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAddress() {
    final addressId = _selectedOrder['addressId'];
    final deliveryAddress =
        (_selectedOrder['shippingAddress'] as Map<String, dynamic>?) ??
            DemoAccountStore.addresses.firstWhere(
              (item) => item['id'] == addressId,
              orElse: () => {},
            );
    final billingAddress = (_selectedOrder['billingAddress']
            as Map<String, dynamic>?) ??
        DemoAccountStore.addresses.firstWhere(
          (item) =>
              item['id'] == (_selectedOrder['billingAddressId'] ?? addressId),
          orElse: () => deliveryAddress,
        );

    return _sectionCard(
      title: 'Delivery & billing info',
      titleIcon: Icons.location_on_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _addressInfo('Delivery', deliveryAddress),
          const SizedBox(height: 16),
          _addressInfo('Billing', billingAddress),
        ],
      ),
    );
  }

  Widget _addressInfo(String label, Map<String, dynamic> address) {
    final name = _stringValue(address['name'], fallback: 'Demo User');
    final formattedAddress = DemoAccountStore.formatAddress(address);
    final phone = _stringValue(address['phone'], fallback: '9999999999');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.primary1.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.home_rounded,
              color: AppColors.primary1, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 4),
              Text(name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 4),
              Text(
                formattedAddress.isEmpty
                    ? 'Address unavailable'
                    : formattedAddress,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 4),
              Text(
                '+91 $phone',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primary2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPayment() {
    final replacement = _selectedOrder['paymentMethod'] == 'REPLACEMENT';
    final paymentMethod = switch (_selectedOrder['paymentMethod']) {
      'REPLACEMENT' => 'No-charge replacement',
      'COD' => 'Cash on delivery',
      'RAZORPAY' => 'Razorpay',
      final String method when method.isNotEmpty => method,
      _ => 'Unavailable',
    };
    final status = replacement
        ? 'No charge'
        : _selectedOrder['paymentStatus']?.toString() ?? 'Unavailable';
    final settled = replacement || status == 'Paid';

    return _sectionCard(
      title: 'Payment Details',
      titleIcon: Icons.payment_rounded,
      child: Column(
        children: [
          _paymentRow('Payment Method', paymentMethod,
              Icons.account_balance_wallet_rounded),
          const SizedBox(height: 12),
          _paymentRow('Payment Status', status,
              settled ? Icons.check_circle_rounded : Icons.info_outline_rounded,
              valueColor: settled ? AppColors.success : null),
        ],
      ),
    );
  }

  Widget _paymentRow(String label, String value, IconData icon,
      {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: valueColor ?? AppColors.muteIconColor),
        const SizedBox(width: 10),
        Expanded(
            child: Text(label,
                style: TextStyle(
                    color: WorkspacePalette.muted(context, AppColors.black2),
                    fontSize: 13))),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? AppColors.black1,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildSummary() {
    final subtotal = _toDouble(
      _selectedOrder['subtotal'] ??
          _selectedOrder['total'] ??
          _selectedOrder['amount'],
    );
    final shipping = _toDouble(_selectedOrder['shipping']);
    final tax = _toDouble(_selectedOrder['tax']);
    final total =
        _toDouble(_selectedOrder['total'] ?? _selectedOrder['amount']);

    return _sectionCard(
      title: 'Payment summary',
      titleIcon: Icons.receipt_long_rounded,
      child: Column(
        children: [
          SummaryRow('Subtotal', '₹${subtotal.toStringAsFixed(2)}'),
          SummaryRow('Shipping', '₹${shipping.toStringAsFixed(2)}'),
          SummaryRow('GST', '₹${tax.toStringAsFixed(2)}'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(),
          ),
          SummaryRow('Total', '₹${total.toStringAsFixed(2)}', isTotal: true),
        ],
      ),
    );
  }

  Widget _buildActions() {
    final actions = [
      {'icon': Icons.download_rounded, 'label': 'Invoice'},
      if (_selectedOrder['status'] == 'Delivered') ...[
        {'icon': Icons.assignment_return_rounded, 'label': 'Return'},
        {'icon': Icons.route_outlined, 'label': 'Return status'},
      ],
      {'icon': Icons.support_agent_rounded, 'label': 'Support'},
    ];
    return _sectionCard(
      title: 'Quick actions',
      titleIcon: Icons.flash_on_rounded,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 2.8,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: actions.length,
        itemBuilder: (_, i) {
          return OutlinedButton.icon(
            onPressed: _requestingReturn && actions[i]['label'] == 'Return'
                ? null
                : () {
                    switch (actions[i]['label']) {
                      case 'Invoice':
                        _shareInvoice();
                      case 'Return':
                        _requestReturn();
                      case 'Return status':
                        Get.toNamed('/returnStatus',
                            parameters: {'id': _orderId});
                      case 'Support':
                        Get.toNamed('/support');
                    }
                  },
            icon: Icon(actions[i]['icon'] as IconData, size: 16),
            label: Text(actions[i]['label'] as String,
                style: const TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppColors.buttonRadius)),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReviewSection() {
    final ratingLabels = ['Terrible', 'Bad', 'Okay', 'Good', 'Excellent'];

    return Container(
      decoration: BoxDecoration(
        color: WorkspacePalette.surface(context, AppColors.white),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary1.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          if (_products.length > 1)
            Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<String>(
                initialValue: _reviewItemId,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Product to review'),
                items: [
                  for (final item in _products)
                    DropdownMenuItem(
                      value: item['orderItemId'].toString(),
                      child: Text(item['name'].toString(),
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _reviewItemId = value),
              ),
            ),
          // Gradient header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary1, AppColors.gradientEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: const Row(
              children: [
                Icon(Icons.star_rounded, color: AppColors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'Rate this order',
                  style: TextStyle(
                      color: AppColors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Star row — uniform size prevents overflow when all 5 are filled
                Center(
                  child: FittedBox(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(5, (index) {
                        final filled = index < _rating;
                        return GestureDetector(
                          onTap: () => setState(() => _rating = index + 1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 6),
                            child: Icon(
                              filled
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: filled
                                  ? AppColors.statusBtnYellow
                                  : AppColors.greyLight,
                              size: 42,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),

                // Rating label pill
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _rating > 0
                      ? Center(
                          key: ValueKey(_rating),
                          child: Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primary1.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              ratingLabels[_rating - 1],
                              style: const TextStyle(
                                color: AppColors.primary1,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox(height: 14, key: ValueKey(0)),
                ),

                const SizedBox(height: 18),

                // Review text field
                CommonInputField.field(
                  controller: _reviewController,
                  maxLines: 4,
                  maxLength: 500,
                  hintText: 'Share your experience with this order...',
                  fillColor:
                      WorkspacePalette.field(context, const Color(0xFFF6F8FA)),
                  radius: 14,
                  contentPadding: const EdgeInsets.all(14),
                  showCounter: true,
                ),

                const SizedBox(height: 18),

                _buildPhotosSection(),

                const SizedBox(height: 22),

                _buildSubmitButton(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotosSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Add Photos',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(width: 6),
            Text(
              '${_reviewImages.length}/$_maxImages',
              style: TextStyle(
                  color:
                      WorkspacePalette.muted(context, AppColors.muteIconColor),
                  fontSize: 12),
            ),
            const Spacer(),
            if (_reviewImages.length < _maxImages)
              GestureDetector(
                onTap: _pickImages,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary1.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.primary1.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.add_photo_alternate_rounded,
                          size: 15, color: AppColors.primary1),
                      SizedBox(width: 4),
                      Text('Add',
                          style: TextStyle(
                              color: AppColors.primary1,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_reviewImages.isEmpty)
          GestureDetector(
            onTap: _pickImages,
            child: Container(
              width: double.infinity,
              height: 90,
              decoration: BoxDecoration(
                color:
                    WorkspacePalette.surface(context, const Color(0xFFF6F8FA)),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFDDE1E7), width: 1.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_rounded,
                      size: 30,
                      color: AppColors.primary1.withValues(alpha: 0.55)),
                  const SizedBox(height: 6),
                  Text('Tap to add photos',
                      style: TextStyle(
                          color: WorkspacePalette.muted(
                              context, AppColors.muteIconColor),
                          fontSize: 12)),
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _reviewImages.length +
                  (_reviewImages.length < _maxImages ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                if (index == _reviewImages.length) {
                  return GestureDetector(
                    onTap: _pickImages,
                    child: Container(
                      width: 92,
                      decoration: BoxDecoration(
                        color: AppColors.primary1.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.primary1.withValues(alpha: 0.25)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.add_rounded,
                              color: AppColors.primary1, size: 26),
                          SizedBox(height: 4),
                          Text('Add',
                              style: TextStyle(
                                  color: AppColors.primary1,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  );
                }

                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 92,
                        height: 92,
                        child: _buildImagePreview(_reviewImages[index]),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _removeImage(index),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded,
                              size: 13, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildImagePreview(XFile xFile) {
    if (kIsWeb) {
      return FutureBuilder<Uint8List>(
        future: xFile.readAsBytes(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return Image.memory(snapshot.data!, fit: BoxFit.cover);
          }
          return Container(
            color: WorkspacePalette.field(context, AppColors.white1),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    }
    return Image.file(File(xFile.path), fit: BoxFit.cover);
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _isSubmitting
            ? Container(
                key: const ValueKey('loading'),
                decoration: BoxDecoration(
                  gradient: AppColors.buttonGradient,
                  borderRadius: BorderRadius.circular(AppColors.buttonRadius),
                ),
                child: const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: AppColors.white, strokeWidth: 2.5),
                  ),
                ),
              )
            : Container(
                key: const ValueKey('submit'),
                decoration: BoxDecoration(
                  gradient: AppColors.buttonGradient,
                  borderRadius: BorderRadius.circular(AppColors.buttonRadius),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary1.withValues(alpha: 0.38),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _submitReview,
                    borderRadius: BorderRadius.circular(14),
                    splashColor: Colors.white.withValues(alpha: 0.15),
                    child: const Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.send_rounded,
                              color: AppColors.white, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Submit review',
                            style: TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class SummaryRow extends StatelessWidget {
  final String title;
  final String value;
  final bool isTotal;

  const SummaryRow(this.title, this.value, {super.key, this.isTotal = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isTotal
                  ? WorkspacePalette.text(context, AppColors.black1)
                  : WorkspacePalette.muted(context, AppColors.black2),
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w400,
              fontSize: isTotal ? 15 : 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: isTotal
                  ? AppColors.primary2
                  : WorkspacePalette.text(context, AppColors.black),
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
              fontSize: isTotal ? 17 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
