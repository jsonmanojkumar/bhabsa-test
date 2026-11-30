import 'package:get/get.dart';

import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class CategoriesController extends GetxController {
  final selectedCategoryId = ''.obs;
  final categories = <Json>[].obs;
  final loading = true.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    try {
      final rows = await customerCategories();
      if (isClosed) return;
      categories.assignAll(rows);
      if (!rows.any(
          (category) => field(category, 'id') == selectedCategoryId.value)) {
        selectedCategoryId.value = rows.isEmpty ? '' : field(rows.first, 'id');
      }
    } catch (_) {
      if (!isClosed) error.value = 'Unable to load categories.';
    } finally {
      if (!isClosed) loading.value = false;
    }
  }

  void selectCategory(String categoryId) =>
      selectedCategoryId.value = categoryId;

  void viewCategory(String categoryId) {
    Get.toNamed('/search',
        arguments: {'subcategoryId': categoryId, 'browseCategory': true},
        preventDuplicates: false);
  }
}
