import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import '../../wishlist/controller/wishlist_controller.dart';
import 'package:flutter/material.dart'
    show ScrollController, TextEditingController;
import 'package:get/get.dart';
import '../../cart/controller/cart_controller.dart';

class SearchController extends GetxController {
  static SearchController ensureInitialized() {
    if (Get.isRegistered<SearchController>()) {
      return Get.find<SearchController>();
    }
    return Get.put(SearchController(), permanent: true);
  }

  final browseCatalog = false.obs;
  final RxString searchQuery = ''.obs;
  final RxBool isGrid = true.obs;
  bool _hasInitializedLayoutMode = false;
  final RxList<String> selectedCategories = <String>[].obs;
  final RxDouble minRating = 0.0.obs;
  final RxBool inStockOnly = false.obs;
  final RxBool discountedOnly = false.obs;
  final RxBool favoritesOnly = false.obs;
  final RxString sortBy = 'Relevance'.obs;
  final RxDouble minPrice = 0.0.obs;
  final RxDouble maxPrice = 1.0.obs;
  final RxString deliveryTimeFilter = 'Any'.obs;
  final RxString ratingFilter = 'Any'.obs;
  final RxBool freeDeliveryOnly = false.obs;
  final RxBool newArrivalsOnly = false.obs;

  final List<String> sortOptions = const [
    'Relevance',
    'Price: Low to High',
    'Price: High to Low',
    'Rating: High to Low',
    'Discount: High to Low',
  ];

  final List<String> ratingOptions = const [
    'Any',
    '4.5+',
    '4.0+',
    '3.5+',
  ];

  final recentSearches = <String>[].obs;
  final _allProducts = <Json>[];
  final categoryFacets = <Json>[].obs;
  final attributeFacets = <Json>[].obs;
  final selectedAttributes = <String, Set<String>>{}.obs;
  final changedPrice = false.obs;
  final filtersApplied = false.obs;
  final priceCeiling = 1.0.obs;
  final totalResults = 0.obs;
  final searchError = ''.obs;
  final deliveryOptions = <String>['Any'].obs;
  final productScope = RxnInt();
  final scopeCategories = <String>[].obs;
  Timer? _searchTimer;
  int _request = 0;
  int _page = 0;
  Object? _lastCategoryNavigation;

  bool get hasMore => totalResults.value > products.length;
  List<String> get filterSections => [
        'Sort',
        'Category',
        if (categoryFacets.any((row) => integer(row['parentId']) > 0))
          'Subcategory',
        if (deliveryOptions.length > 1) 'Delivery Time',
        'Ratings',
        'In Stock',
        'Discount',
        if (customerApi.account.value != null) 'Favorites',
        'Price',
        'Free Delivery',
        'New Arrivals',
        for (final row in attributeFacets) 'Attribute: ${row['code']}',
      ];

  String filterLabel(String key) => key.startsWith('Attribute: ')
      ? field(
          attributeFacets.firstWhereOrNull(
                  (row) => 'Attribute: ${row['code']}' == key) ??
              {},
          'label')
      : key;

  String facetValueLabel(Json facet, String value) {
    if (facet['type'] == 'boolean') {
      return switch (value) { 'true' => 'Yes', 'false' => 'No', _ => value };
    }
    final unit = field(facet, 'unit').trim();
    if (unit.isEmpty || num.tryParse(value) == null) return value;
    return unit == '%' ? '$value%' : '$value $unit';
  }

  void toggleAttribute(String key, String value) {
    final values = {...?selectedAttributes[key]};
    if (!values.add(value)) values.remove(value);
    if (values.isEmpty) {
      selectedAttributes.remove(key);
    } else {
      selectedAttributes[key] = values;
    }
  }

  void _queueSearch() {
    _searchTimer?.cancel();
    final revision = ++_request;
    _searchTimer =
        Timer(const Duration(milliseconds: 250), () => _fetch(1, revision));
  }

  Future<void> _fetch(int page, int revision) async {
    isLoadingMore.value = true;
    searchError.value = '';
    try {
      final rating =
          double.tryParse(ratingFilter.value.replaceAll('+', '')) ?? 0;
      final delivery = int.tryParse(deliveryTimeFilter.value.split(' ').last);
      final sort = switch (sortBy.value) {
        'Price: Low to High' => 'price-asc',
        'Price: High to Low' => 'price-desc',
        'Rating: High to Low' => 'rating',
        'Discount: High to Low' => 'discount',
        'Delivery Time' => 'delivery',
        _ => 'newest',
      };
      final result = object(await customerApi.request('/products/search',
          method: 'POST',
          authenticated: favoritesOnly.value && customerApi.userId != 0,
          body: {
            'q': searchQuery.value.trim(),
            'page': page,
            'limit': _pageSize,
            'sort': sort,
            'categoryIds': (selectedCategories.isEmpty
                    ? scopeCategories
                    : selectedCategories)
                .map(int.tryParse)
                .whereType<int>()
                .where((id) => id > 0)
                .toSet()
                .toList(),
            if (productScope.value != null) 'productId': productScope.value,
            if (selectedAttributes.isNotEmpty)
              'attributes': selectedAttributes
                  .map((key, value) => MapEntry(key, value.toList())),
            if (changedPrice.value) 'minPrice': minPrice.value,
            if (changedPrice.value) 'maxPrice': maxPrice.value,
            if (rating > 0 || minRating.value > 0)
              'minRating': rating > minRating.value ? rating : minRating.value,
            if (delivery != null) 'maxDeliveryDays': delivery,
            if (inStockOnly.value) 'inStock': true,
            if (discountedOnly.value) 'discounted': true,
            if (favoritesOnly.value && customerApi.userId != 0)
              'favorites': true,
            if (freeDeliveryOnly.value) 'freeDelivery': true,
            if (newArrivalsOnly.value) 'newArrivals': true,
          }));
      if (isClosed || revision != _request) return;
      final rows = records(result['products']).map(catalogProduct).toList();
      if (page == 1) _allProducts.clear();
      _allProducts.addAll(rows);
      products.assignAll(_allProducts);
      final wishlist = WishlistController.ensureInitialized();
      final wishlistIds =
          wishlist.wishlistItems.map((row) => field(row, 'id')).toSet();
      favorites.assignAll(
          products.map((row) => wishlistIds.contains(field(row, 'id'))));
      displayedCount.value = products.length;
      totalResults.value = integer(object(result['pagination'])['total']);
      _page = page;
      final facets = object(result['facets']);
      categoryFacets.assignAll(records(facets['categories']));
      attributeFacets.assignAll(records(facets['attributes']));
      final maximum = amount(facets['maxPrice']);
      final ceiling = maximum > 0 ? maximum : 1.0;
      priceCeiling.value = changedPrice.value && maxPrice.value > ceiling
          ? maxPrice.value
          : ceiling;
      if (!changedPrice.value) maxPrice.value = ceiling;
      deliveryOptions.assignAll([
        'Any',
        for (final days in (facets['deliveryDays'] as List? ?? []))
          'Within $days',
      ]);
    } catch (error) {
      if (!isClosed && revision == _request) {
        searchError.value = error.toString();
      }
    } finally {
      if (!isClosed && revision == _request) isLoadingMore.value = false;
    }
  }

  final RxList<Map<String, dynamic>> products = <Map<String, dynamic>>[].obs;

  final RxList<bool> favorites = <bool>[].obs;

  // Pagination
  static const int _pageSize = 20;
  final displayedCount = 20.obs;
  final isLoadingMore = false.obs;
  final scrollController = ScrollController();
  final searchTextController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    _restoreRecent();
    products.assignAll(_allProducts);
    favorites.assignAll(List<bool>.filled(_allProducts.length, false));
    scrollController.addListener(_onScroll);
    if (Uri.tryParse(Get.currentRoute)?.path != '/search') return;
    final arguments = Get.arguments;
    if (arguments is Map) {
      browseCatalog.value = arguments['browseAll'] == true;
      final category =
          integer(arguments['subcategoryId'] ?? arguments['categoryId']);
      if (category > 0) scopeCategories.assignAll(['$category']);
      final product = integer(arguments['productId']);
      if (product > 0) productScope.value = product;
      filtersApplied.value = category > 0 || product > 0;
    }
    final initialQuery = Get.parameters['q'] ??
        (arguments is String
            ? arguments
            : arguments is Map
                ? (arguments['query']?.toString() ?? '')
                : '');
    if (initialQuery.trim().isNotEmpty) {
      submitSearch(initialQuery);
    } else {
      _queueSearch();
    }
  }

  void initializeLayoutMode(double screenWidth) {
    if (_hasInitializedLayoutMode) return;
    isGrid.value = screenWidth >= 600;
    _hasInitializedLayoutMode = true;
  }

  @override
  void onClose() {
    _searchTimer?.cancel();
    scrollController.dispose();
    searchTextController.dispose();
    super.onClose();
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final pos = scrollController.position;
    // extentAfter is the remaining scrollable content below the viewport
    if (pos.extentAfter < 400 && !isLoadingMore.value && hasMore) {
      loadMore();
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || isLoadingMore.value || _searchTimer?.isActive == true) {
      return;
    }
    await _fetch(_page + 1, _request);
  }

  Future<void> refreshResults() async {
    _searchTimer?.cancel();
    await _fetch(1, ++_request);
  }

  void updateSearchQuery(String query) {
    searchQuery.value = query;
    _queueSearch();
  }

  void submitSearch(String query) {
    final normalizedQuery = query.trim();
    searchTextController.text = normalizedQuery;
    searchQuery.value = normalizedQuery;
    if (normalizedQuery.isNotEmpty) {
      recentSearches.removeWhere(
        (recent) => recent.toLowerCase() == normalizedQuery.toLowerCase(),
      );
      recentSearches.insert(0, normalizedQuery);
      if (recentSearches.length > 8) {
        recentSearches.removeRange(8, recentSearches.length);
      }
      _persistRecent();
    }
    _queueSearch();
  }

  void applyRouteScope(dynamic arguments) {
    final args = arguments is Map ? arguments : const {};
    final category = integer(args['subcategoryId'] ?? args['categoryId']);
    final product = integer(args['productId']);
    browseCatalog.value = args['browseAll'] == true;
    final browse = (browseCatalog.value ||
            args['browseCategory'] == true ||
            args['headerSearch'] == true) &&
        !identical(_lastCategoryNavigation, arguments);
    if (browse) _lastCategoryNavigation = arguments;
    final previous = scopeCategories.firstOrNull;
    final next = category > 0 ? '$category' : null;
    if (!browse &&
        previous == next &&
        productScope.value == (product > 0 ? product : null)) {
      return;
    }
    scopeCategories.assignAll(next == null ? [] : [next]);
    productScope.value = product > 0 ? product : null;
    attributeFacets.clear();
    selectedCategories.clear();
    selectedAttributes.clear();
    if (browse || Get.parameters['q']?.isNotEmpty == true) {
      searchQuery.value = '';
      searchTextController.clear();
      resetFilters();
    } else {
      applyFilters();
    }
  }

  Object? _lastQueryRoute;

  void applySearchRoute(
      String query, Object? arguments, Object? routeIdentity) {
    if (routeIdentity != null && identical(routeIdentity, _lastQueryRoute)) {
      return;
    }
    _lastQueryRoute = routeIdentity;
    applyRouteScope(arguments);
    if (query.trim().isNotEmpty && searchQuery.value != query.trim()) {
      submitSearch(query);
    } else if (_request == 0) {
      _queueSearch();
    }
  }

  void searchFromHeader(String query) {
    applyRouteScope({'headerSearch': true});
    submitSearch(query);
  }

  void retrySearch() => _queueSearch();

  static const _recentKey = 'storefront_recent_searches';

  Future<void> _restoreRecent() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!isClosed && recentSearches.isEmpty) {
        recentSearches.assignAll(preferences.getStringList(_recentKey) ?? []);
      }
    } catch (_) {
      // Search remains available when device storage is unavailable.
    }
  }

  Future<void> _persistRecent() async {
    final searches = recentSearches.toList();
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(_recentKey, searches);
    } catch (_) {
      // The current session still keeps the search history.
    }
  }

  Future<List<String>> autocompleteOptions(String query) async {
    final term = query.trim();
    final history = recentSearches.where(
      (search) => search.toLowerCase().contains(term.toLowerCase()),
    );
    if (term.length < 2) return history.take(8).toList();
    try {
      final result = object(await customerApi.request(
        '/products/search',
        method: 'POST',
        body: {'q': term, 'page': 1, 'limit': 8},
      ));
      final seen = <String>{};
      final products = records(result['products']);
      final keywords = term.toLowerCase().split(RegExp(r'\s+'));
      final tags = products
          .expand((product) => records(product['commonDetails']))
          .expand((detail) => [
                if (detail['tags'] case final List tags)
                  ...tags.whereType<String>(),
                if (detail['collections'] case final List collections)
                  ...collections.whereType<String>(),
              ])
          .where((tag) => keywords.every(tag.toLowerCase().contains))
          .toSet()
          .take(3);
      return [
        ...tags,
        ...products.map((row) => field(row, 'productName')),
        ...history,
      ]
          .where((name) => name.isNotEmpty && seen.add(name.toLowerCase()))
          .take(8)
          .toList();
    } catch (_) {
      return history.take(8).toList();
    }
  }

  void openProductDetails(int index) {
    if (index < 0 || index >= products.length) return;
    Get.toNamed(
      '/productDetails',
      arguments: Map<String, dynamic>.from(products[index]),
      parameters: {'id': '${products[index]['id']}'},
    );
  }

  void clearSearch() {
    searchQuery.value = '';
    searchTextController.clear();
    applyFilters();
  }

  void toggleCategory(String category) {
    if (selectedCategories.contains(category)) {
      selectedCategories.remove(category);
    } else {
      bool containsAncestor(String child, String ancestor) {
        final visited = <String>{};
        for (var id = child; id.isNotEmpty && id != '0' && visited.add(id);) {
          if (id == ancestor) return true;
          final row =
              categoryFacets.firstWhereOrNull((row) => field(row, 'id') == id);
          id = field(row ?? {}, 'parentId');
        }
        return false;
      }

      selectedCategories.removeWhere((id) =>
          containsAncestor(category, id) || containsAncestor(id, category));
      selectedCategories.add(category);
    }
    selectedAttributes.clear();
    attributeFacets.clear();
    applyFilters();
  }

  void removeCategory(String category) {
    selectedCategories.remove(category);
    selectedAttributes.clear();
    attributeFacets.clear();
    applyFilters();
  }

  void clearRecentSearches() {
    recentSearches.clear();
    _persistRecent();
    Get.snackbar(
      'Cleared',
      'Recent searches cleared',
      duration: const Duration(seconds: 1),
    );
  }

  void selectRecentSearch(String search) {
    submitSearch(search);
  }

  void removeRecentSearch(String search) {
    recentSearches.remove(search);
    _persistRecent();
  }

  Future<void> toggleFavorite(int index) async {
    if (index < 0 || index >= products.length) return;
    final row = products[index];
    final wishlist = WishlistController.ensureInitialized();
    await wishlist.toggleProduct(row);
    if (isClosed) return;
    if (favoritesOnly.value) {
      applyFilters();
    } else {
      final wishlistIds =
          wishlist.wishlistItems.map((row) => field(row, 'id')).toSet();
      favorites.assignAll(
          products.map((row) => wishlistIds.contains(field(row, 'id'))));
    }
  }

  void addToCart(int index) {
    if (index < 0 || index >= products.length) return;

    final product = products[index];
    final price = _parseMoney(product['price']);
    CartController.ensureInitialized().addMapProductToCart({
      ...product,
      'id': product['id'] ?? 'search_$index',
      'price': price,
      'originalPrice': _parseMoney(product['oldPrice']),
      'rating': _parseDouble(product['rating']),
      'reviewCount': 20 + (index * 7),
      'category': product['category'] ?? 'General',
      'stock': product['stock'] ?? 50,
    });
  }

  void updatePriceRange(double min, double max) {
    changedPrice.value = true;
    minPrice.value = min;
    maxPrice.value = max;
  }

  void updateMinRating(double rating) {
    minRating.value = rating;
  }

  void updateInStockOnly(bool value) {
    inStockOnly.value = value;
  }

  void updateDiscountedOnly(bool value) {
    discountedOnly.value = value;
  }

  void updateFavoritesOnly(bool value) {
    favoritesOnly.value = value;
  }

  void updateSortBy(String value) {
    sortBy.value = value;
    applyFilters();
  }

  void updateDeliveryTimeFilter(String value) {
    deliveryTimeFilter.value = value;
  }

  void updateRatingFilter(String value) {
    ratingFilter.value = value;
  }

  void updateFreeDeliveryOnly(bool value) {
    freeDeliveryOnly.value = value;
  }

  void updateNewArrivalsOnly(bool value) {
    newArrivalsOnly.value = value;
  }

  void applyFilters() {
    filtersApplied.value = true;
    _queueSearch();
  }

  void resetFilters() {
    selectedCategories.clear();
    selectedAttributes.clear();
    changedPrice.value = false;
    minRating.value = 0.0;
    inStockOnly.value = false;
    discountedOnly.value = false;
    favoritesOnly.value = false;
    sortBy.value = 'Relevance';
    minPrice.value = 0.0;
    maxPrice.value = priceCeiling.value;
    deliveryTimeFilter.value = 'Any';
    ratingFilter.value = 'Any';
    freeDeliveryOnly.value = false;
    newArrivalsOnly.value = false;
    applyFilters();
  }

  double _parseMoney(dynamic value) {
    final String source = value?.toString() ?? '0';
    final String normalized = source.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(normalized) ?? 0.0;
  }

  double _parseDouble(dynamic value) {
    return double.tryParse(value?.toString() ?? '0') ?? 0.0;
  }
}
