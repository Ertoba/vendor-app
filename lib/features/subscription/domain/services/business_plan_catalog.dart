import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';

class BusinessPlanCatalog {
  static Future<List<Packages>?> load({
    required Future<PackageModel?> Function() fetch,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    try {
      return (await fetch().timeout(timeout))?.packages;
    } catch (_) {
      return null;
    }
  }

  static int activeIndex(List<Packages> packages, int? currentId) =>
      currentId == null ? -1 : packages.indexWhere((plan) => plan.id == currentId);
}
