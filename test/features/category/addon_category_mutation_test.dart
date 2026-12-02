import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/config_model.dart';
import 'package:sixam_mart_store/features/addon/controllers/addon_controller.dart';
import 'package:sixam_mart_store/features/addon/domain/repositories/addon_repository.dart';
import 'package:sixam_mart_store/features/addon/domain/services/addon_service_interface.dart';
import 'package:sixam_mart_store/features/category/controllers/category_controller.dart';
import 'package:sixam_mart_store/features/category/domain/models/category_model.dart';
import 'package:sixam_mart_store/features/category/domain/repositories/category_repository.dart';
import 'package:sixam_mart_store/features/category/domain/services/category_service_interface.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';

class _SplashService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Splash extends SplashController {
  _Splash() : super(splashServiceInterface: _SplashService());
  @override
  ConfigModel get configModel => ConfigModel(systemTaxType: 'order_wise');
}

class _Api extends ApiClient {
  _Api(SharedPreferences preferences)
    : super(appBaseUrl: 'https://example.invalid', sharedPreferences: preferences);
  Response response = const Response(statusCode: 200);
  @override
  Future<Response> postData(String uri, dynamic body,
    {Map<String, String>? headers, bool handleError = true}) async => response;
  @override
  Future<Response> putData(String uri, dynamic body,
    {Map<String, String>? headers, bool handleError = true}) async => response;
  @override
  Future<Response> deleteData(String uri,
    {Map<String, String>? headers, bool handleError = true}) async => response;
  @override
  Future<Response> postMultipartData(String uri, Map<String, String> body,
    List<MultipartBody> multipartBody, {List<MultipartDocument>? multipartDocument,
    Map<String, String>? headers, bool handleError = true}) async => response;
}

class _Addons implements AddonServiceInterface {
  int mutations = 0;
  Completer<bool>? pending;
  Completer<List<AddOns>?>? pendingRead;
  bool throwMutation = false;
  bool throwRead = false;
  Future<bool> mutate() {
    mutations++;
    if (throwMutation) throw StateError('mock private provider detail');
    return pending?.future ?? Future.value(true);
  }
  @override
  Future<bool> addAddon(AddOns addonModel) => mutate();
  @override
  Future<bool> updateAddon(AddOns addonModel) => mutate();
  @override
  Future<bool> deleteAddon(int? id) => mutate();
  @override
  Future<List<AddOns>?> getAddonList() async {
    if (throwRead) throw StateError('mock read failed');
    return pendingRead?.future ?? [AddOns(id: 1)];
  }
  @override
  List<int?> prepareAddonIds(List<AddOns> list) => list.map((row) => row.id).toList();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AddonController extends AddonController {
  _AddonController(_Addons service) : super(addonServiceInterface: service);
  int successes = 0;
  int failures = 0;
  @override
  void onAddonSaved(String message) { successes++; }
  @override
  void onAddonError() { failures++; }
}

class _Categories implements CategoryServiceInterface {
  int mutations = 0;
  Completer<CategoryModel?>? pending;
  Completer<bool>? pendingUpdate;
  Completer<List<CategoryModel>?>? pendingRead;
  bool throwMutation = false;
  bool throwRead = false;
  @override
  Future<CategoryModel?> addStoreCategory(List<Translation> rows, String priority, XFile? image) {
    mutations++;
    if (throwMutation) throw StateError('mock private provider detail');
    return pending?.future ?? Future.value(CategoryModel(id: 5, name: 'mock'));
  }
  @override
  Future<bool> updateStoreCategory(int id, List<Translation> rows, String priority, XFile? image) {
    mutations++;
    if (throwMutation) throw StateError('mock private provider detail');
    return pendingUpdate?.future ?? Future.value(true);
  }
  @override
  Future<List<CategoryModel>?> getMyCategoryList({String search = ''}) async {
    if (throwRead) throw StateError('mock read failed');
    return pendingRead?.future ?? [CategoryModel(id: 5)];
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CategoryController extends CategoryController {
  _CategoryController(_Categories service) : super(categoryServiceInterface: service);
  int successes = 0;
  int failures = 0;
  @override
  void onCategoryCreated() { successes++; }
  @override
  void onCategoryUpdated() { successes++; }
  @override
  void onCategorySaveError() { failures++; }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Api api;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    api = _Api(await SharedPreferences.getInstance());
    Get.put<SplashController>(_Splash());
  });
  tearDown(() => Get.reset());

  for (final code in [200, 201, 202, 204]) {
    test('all addon mutations accept HTTP $code', () async {
      api.response = Response(statusCode: code);
      final repo = AddonRepository(apiClient: api);
      expect(await repo.add(AddOns(name: 'mock', price: 1)), isTrue);
      expect(await repo.updateAddon(AddOns(id: 1, name: 'mock', price: 1)), isTrue);
      expect(await repo.delete(1), isTrue);
    });
  }
  test('addon mutations do not turn validation failures into success', () async {
    api.response = const Response(statusCode: 422, body: {'message': 'mock'});
    final repo = AddonRepository(apiClient: api);
    expect(await repo.add(AddOns()), isFalse);
    expect(await repo.updateAddon(AddOns(id: 1)), isFalse);
    expect(await repo.delete(1), isFalse);
  });

  final category = {'id': 7, 'name': 'mock category', 'status': 1, 'priority': 0};
  for (final shape in ['direct', 'legacy', 'data', 'envelope']) {
    test('category create accepts201 $shape resource with usable identifier', () async {
      final dynamic payload = switch (shape) {
        'legacy' => {'category': category},
        'data' => {'data': category},
        'envelope' => {'identical_code': 'default_store_201', 'content': category, 'message': 'Created'},
        _ => category,
      };
      api.response = Response(statusCode: 201, body: payload);
      final result = await CategoryRepository(apiClient: api).addStoreCategory([], '0', null);
      expect(result!.id, 7);
      expect(result.name, 'mock category');
    });
  }
  test('legacy category200 remains compatible; missingID is not invented success', () async {
    final repo = CategoryRepository(apiClient: api);
    api.response = Response(statusCode: 200, body: {'category': category});
    expect((await repo.addStoreCategory([], '0', null))!.id, 7);
    api.response = const Response(statusCode: 201, body: {'message': 'Created'});
    await expectLater(repo.addStoreCategory([], '0', null), throwsFormatException);
    api.response = const Response(statusCode: 403, body: {'errors': []});
    expect(await repo.addStoreCategory([], '0', null), isNull);
  });
  test('category update/delete/status honor2xx and reject422', () async {
    final repo = CategoryRepository(apiClient: api);
    for (final code in [204, 422]) {
      api.response = Response(statusCode: code);
      expect(await repo.updateStoreCategory(7, [], '0', null), code == 204);
      expect(await repo.deleteStoreCategory(7), code == 204);
      expect(await repo.updateCategoryStatus(7, 1), code == 204);
    }
  });

  for (final operation in ['add', 'update', 'delete']) {
    test('addon $operation blocks duplicate pending request and releases saving', () async {
      final service = _Addons()..pending = Completer<bool>();
      final controller = _AddonController(service);
      Future<void> mutate() => switch (operation) {
        'update' => controller.updateAddon(AddOns(id: 1)),
        'delete' => controller.deleteAddon(1),
        _ => controller.addAddon(AddOns()),
      };
      final first = mutate();
      await mutate();
      expect(service.mutations, 1);
      expect(controller.isLoading, isTrue);
      service.pending!.complete(true);
      await first;
      expect(controller.isLoading, isFalse);
      expect(controller.successes, 1);
    });
  }
  test('addon exceptions release guard and do not show raw exception', () async {
    final service = _Addons()..throwMutation = true;
    final controller = _AddonController(service);
    await controller.addAddon(AddOns());
    expect(controller.isLoading, isFalse);
    expect(controller.failures, 1);
    expect(controller.successes, 0);
    service.throwMutation = false;
    await controller.addAddon(AddOns());
    expect(controller.successes, 1);
  });
  test('addon success does not wait for list refresh; refresh errors stay contained', () async {
    final service = _Addons()..pendingRead = Completer<List<AddOns>?>();
    final controller = _AddonController(service);
    await controller.addAddon(AddOns());
    expect(controller.successes, 1);
    expect(controller.isLoading, isFalse);
    service.pendingRead!.completeError(StateError('mock refresh failure'));
    await Future<void>.delayed(Duration.zero);
    expect(controller.addonLoadFailed, isTrue);
    service.pendingRead = null;
    await controller.getAddonList();
    expect(controller.addonLoadFailed, isFalse);
    expect(controller.addonList!.single.id, 1);
  });

  test('category create blocks duplicate and concurrent update until response', () async {
    final service = _Categories()..pending = Completer<CategoryModel?>();
    final controller = _CategoryController(service);
    final first = controller.addStoreCategoryApi([], '0');
    expect(await controller.addStoreCategoryApi([], '0'), isNull);
    await controller.updateStoreCategoryApi(1, [], '0');
    expect(service.mutations, 1);
    expect(controller.isSubmitLoading, isTrue);
    service.pending!.complete(CategoryModel(id: 7));
    expect((await first)!.id, 7);
    expect(controller.isSubmitLoading, isFalse);
    expect(controller.successes, 1);
  });
  test('category creation success is immediate during stalled list refresh', () async {
    final service = _Categories()..pendingRead = Completer<List<CategoryModel>?>();
    final controller = _CategoryController(service);
    expect((await controller.addStoreCategoryApi([], '0'))!.id, 5);
    expect(controller.successes, 1);
    expect(controller.isSubmitLoading, isFalse);
    expect(service.pendingRead!.isCompleted, isFalse);
    service.pendingRead!.completeError(StateError('mock read failed'));
    await Future<void>.delayed(Duration.zero);
    expect(controller.isMyCategoryLoading, isFalse);
  });
  test('category exceptions always release submit guard and retry works', () async {
    final service = _Categories()..throwMutation = true;
    final controller = _CategoryController(service);
    expect(await controller.addStoreCategoryApi([], '0'), isNull);
    expect(controller.isSubmitLoading, isFalse);
    await controller.updateStoreCategoryApi(1, [], '0');
    expect(controller.isSubmitLoading, isFalse);
    expect(controller.failures, 2);
    expect(controller.successes, 0);
    service.throwMutation = false;
    await controller.addStoreCategoryApi([], '0');
    expect(controller.successes, 1);
  });
}
