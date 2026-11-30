import 'package:get/get.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class SubCategoriesController extends GetxController {
  String? parentCategoryId;
  final subcategories = <Json>[].obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    parentCategoryId = args is Map ? args['id']?.toString() : args?.toString();
    _load();
  }

  Future<void> _load() async {
    try {
      final roots = await customerCategories();
      List<Json> all(List<Json> rows) => [
            for (final row in rows) ...[row, ...all(records(row['children']))],
          ];
      final row =
          all(roots).firstWhereOrNull((row) => row['id'] == parentCategoryId);
      if (isClosed) return;
      final children = records(row?['children']);
      subcategories.assignAll(row == null
          ? roots
          : children.isEmpty
              ? [row]
              : children);
    } catch (error) {
      Get.snackbar('Unable to load categories', error.toString());
    }
  }

  void viewSubCategory(String subcategoryId) {
    Get.toNamed('/search',
        arguments: {'subcategoryId': subcategoryId, 'browseCategory': true},
        preventDuplicates: false);
  }
}
