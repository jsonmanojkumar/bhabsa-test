import 'package:get/get.dart';

import 'store_api.dart';

StoreApi get customerApi => Get.isRegistered<StoreApi>()
    ? Get.find<StoreApi>()
    : Get.put(StoreApi(), permanent: true);

double amount(Object? value) => double.tryParse('$value') ?? 0;

Json catalogProduct(Json row) {
  final pricing = records(row['pricing'])
    ..sort((a, b) => integer(b['id']).compareTo(integer(a['id'])));
  final inventory = records(row['inventory'])
    ..sort((a, b) => integer(b['id']).compareTo(integer(a['id'])));
  final shipping = records(row['shipping'])
    ..sort((a, b) => integer(b['id']).compareTo(integer(a['id'])));
  final delivery = shipping.firstOrNull;
  final deliveryCharge = delivery == null || delivery['freeShipping'] == true
      ? 0.0
      : amount(delivery['shippingCharge']);
  final images = records(row['images'])
    ..sort((a, b) => (b['isPrimary'] == true ? 1 : 0)
        .compareTo(a['isPrimary'] == true ? 1 : 0));
  final urls = images
      .map((row) => customerApi.image(row['imageUrl']))
      .where((url) => url.isNotEmpty)
      .toList();
  final price = pricing.firstOrNull ?? {};
  final stock = inventory.firstOrNull ?? {};
  final rating = object(row['ratingSummary']);
  final variants = records(row['variants']);
  final value = amount(price['sellingPrice']);
  return {
    'id': field(row, 'id'),
    'name': field(row, 'productName'),
    'title': field(row, 'productName'),
    'image': customerApi.previewImage(urls.firstOrNull),
    'images': urls,
    'price': value,
    'originalPrice': price['mrp'] == null ? value : amount(price['mrp']),
    'oldPrice': price['mrp'] == null ? value : amount(price['mrp']),
    'description': row['fullDescription'] ?? row['shortDescription'] ?? '',
    'category': field(row, 'categoryId'),
    'shippingCharge': deliveryCharge,
    'freeDelivery': deliveryCharge == 0,
    'deliveryTime': delivery?['estimatedDeliveryDays'],
    'stock': integer(stock['availableStock']),
    'inStock': stock['allowBackorder'] == true ||
        integer(stock['availableStock']) > 0 ||
        variants.any((variant) => integer(variant['stock']) > 0),
    'rating': amount(rating['averageRating']),
    'reviewCount': integer(rating['totalReviews']),
    'variants': variants,
    'sizes': variants.map((variant) => field(variant, 'variantName')).toList(),
    'colors': <String>[],
    'isBestSeller': row['featured'] == true,
    'reviews': records(row['reviews'])
        .map((review) => {
              ...review,
              'comment': field(review, 'description'),
              'photos': (review['photos'] as List? ?? const [])
                  .map(customerApi.image)
                  .where((url) => url.isNotEmpty)
                  .toList(),
              'date': field(review, 'created_at').split('T').first,
            })
        .toList(),
  };
}

Future<List<Json>> customerProducts(
    {String query = '', String? category, int page = 1}) async {
  final response = object(await customerApi.request('/products', query: {
    'page': '$page',
    'limit': '24',
    if (query.trim().isNotEmpty) 'q': query.trim(),
    if (int.tryParse(category ?? '') != null) 'categoryId': category!,
  }));
  return records(response['products']).map(catalogProduct).toList();
}

Json catalogCategory(Json row) => {
      ...row,
      'id': field(row, 'id'),
      'name': field(row, 'name'),
      'image': customerApi.previewImage(row['image']),
      'children': records(row['children']).map(catalogCategory).toList(),
    };

Future<List<Json>> customerCategories() async =>
    records(await customerApi.request('/categories/categoryTree'))
        .map(catalogCategory)
        .toList();

Json customerAddress(Json row) => {
      ...row,
      'id': field(row, 'id'),
      'name': field(row, 'recipientName'),
      'street': field(row, 'addressLine1'),
      'building': field(row, 'addressLine2'),
      'pincode': field(row, 'postalCode'),
      'type': field(row, 'addressType'),
    };

Json customerOrder(Json row) => {
      ...row,
      'id': field(row, 'id'),
      'status': field(row, 'orderStatus'),
      'date': field(row, 'createdAt').split('T').first,
      'total': amount(row['totalAmount']),
      'subtotal': amount(row['subtotal']),
      'shipping': amount(row['shippingCharge']),
      'tax': amount(row['taxAmount']),
      'shippingAddress': customerAddress(object(row['shippingAddress'])),
      'billingAddress': customerAddress(object(row['billingAddress'])),
      'itemCount': records(row['items'])
          .fold<int>(0, (sum, line) => sum + integer(line['quantity'])),
      'lines': records(row['items'])
          .map((line) => {
                ...line,
                'orderItemId': field(line, 'id'),
                'id': field(line, 'productId'),
                'name': field(line, 'productName'),
                'qty': integer(line['quantity']),
                'price': amount(line['price']),
                'image': '',
              })
          .toList(),
    };
