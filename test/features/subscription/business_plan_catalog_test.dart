import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';
import 'package:sixam_mart_store/features/subscription/domain/services/business_plan_catalog.dart';

void main() {
  test('first response is shown immediately and keeps the current plan', () async {
    final plans = [Packages(id: 7), Packages(id: 8)];
    final actual = await BusinessPlanCatalog.load(fetch: () async => PackageModel(packages: plans));
    expect(actual, same(plans));
    expect(BusinessPlanCatalog.activeIndex(actual!, 8), 1);
    expect(BusinessPlanCatalog.activeIndex(plans, 9), -1);
  });

  test('network failure leaves it possible to load the list on retry', () async {
    expect(await BusinessPlanCatalog.load(fetch: () async => throw StateError('offline')), isNull);
    expect(await BusinessPlanCatalog.load(fetch: () async => PackageModel(packages: [])), isEmpty);
  });

  test('a missing result or stuck request does not spin indefinitely', () async {
    expect(await BusinessPlanCatalog.load(fetch: () async => PackageModel()), isNull);
    expect(await BusinessPlanCatalog.load(fetch: () => Completer<PackageModel?>().future,
        timeout: const Duration(milliseconds: 1)), isNull);
  });
}
