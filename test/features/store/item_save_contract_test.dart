import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/config_model.dart' as config;
import 'package:sixam_mart_store/common/models/vat_tax_model.dart';
import 'package:sixam_mart_store/features/ai/controllers/ai_controller.dart';
import 'package:sixam_mart_store/features/ai/domain/models/other_data_model.dart';
import 'package:sixam_mart_store/features/ai/domain/repositories/ai_repository.dart';
import 'package:sixam_mart_store/features/ai/domain/services/ai_service_interface.dart';
import 'package:sixam_mart_store/features/category/controllers/category_controller.dart';
import 'package:sixam_mart_store/features/category/domain/models/category_model.dart';
import 'package:sixam_mart_store/features/category/domain/models/store_category_feature_disabled.dart';
import 'package:sixam_mart_store/features/category/domain/repositories/category_repository.dart';
import 'package:sixam_mart_store/features/category/domain/services/category_service_interface.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart'
    as profile;
import 'package:sixam_mart_store/features/profile/domain/services/profile_service_interface.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/features/store/domain/repositories/store_repository.dart';
import 'package:sixam_mart_store/features/store/domain/services/store_service_interface.dart';

class _UnusedProfileService implements ProfileServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedSplashService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ProfileController extends ProfileController {
  _ProfileController()
    : super(profileServiceInterface: _UnusedProfileService());

  @override
  profile.ProfileModel get profileModel => profile.ProfileModel(
    id: 7,
    stores: [
      profile.Store(
        id: 20,
        module: profile.Module(id: 5, moduleType: 'parcel'),
      ),
    ],
  );
}

class _SplashController extends SplashController {
  _SplashController() : super(splashServiceInterface: _UnusedSplashService());
  String taxType = 'store_wise';

  @override
  config.Module getStoreModuleConfig() => config.Module(newVariation: true);

  @override
  config.ConfigModel get configModel => config.ConfigModel(
    moduleConfig: config.ModuleConfig(
      module: config.Module(
        stock: false,
        unit: false,
        itemAvailableTime: false,
      ),
    ),
    systemTaxType: taxType,
  );
}

class _CategoryService implements CategoryServiceInterface {
  List<CategoryModel>? result = [];
  Object? error;
  int calls = 0;

  @override
  Future<List<CategoryModel>?> getMyCategoryList({String search = ''}) async {
    calls++;
    if (error != null) throw error!;
    return result;
  }

  @override
  Future<List<CategoryModel>?> getSubCategoryList(
    int? parentID, {
    bool isRestaurantWise = false,
  }) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StoreService implements StoreServiceInterface {
  Response response = const Response(
    statusCode: 201,
    body: {'message': 'Saved'},
  );
  Object? error;
  Completer<Response>? pending;
  int saveCalls = 0;
  int refreshCalls = 0;

  @override
  Future<List<VatTaxModel>?> getVatTaxList() async => [
    VatTaxModel(id: 1, name: 'Fixture tax', taxRate: 18),
  ];

  @override
  Future<ItemModel?> getItemList({
    required String offset,
    required String type,
    required String search,
    int? categoryId,
  }) async {
    refreshCalls++;
    return ItemModel(items: [Item(id: 42)], totalSize: 1);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #addItem) {
      saveCalls++;
      if (error != null) return Future<Response>.error(error!);
      return pending?.future ?? Future<Response>.value(response);
    }
    return super.noSuchMethod(invocation);
  }
}

class _AiService implements AiServiceInterface {
  String? requestedStoreId;

  @override
  Future<OtherDataModel?> generateOtherData({
    required String title,
    required String description,
    required String storeId,
    required String moduleType,
    required String generateFrom,
    required int moduleId,
  }) async {
    requestedStoreId = storeId;
    return OtherDataModel(
      generalData: GeneralData(
        data: Data(
          categoryId: 3,
          nutrition: [],
          allergy: [],
          searchTags: [],
          productType: 'veg',
        ),
      ),
      priceData: PriceData(unitPrice: 10, discountAmount: 0, totalStock: 500),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StoreController extends StoreController {
  _StoreController(_StoreService service)
    : super(storeServiceInterface: service);

  final List<String> savedMessages = [];

  @override
  void onItemSaved(String message) => savedMessages.add(message);
}

class _ApiClient extends ApiClient {
  _ApiClient(SharedPreferences preferences)
    : super(
        appBaseUrl: 'https://example.invalid',
        sharedPreferences: preferences,
      );

  Response response = const Response(statusCode: 500);
  Map<String, String>? postedFields;

  @override
  Future<Response> getData(
    String uri, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
    bool handleError = true,
  }) async => response;

  @override
  Future<Response> postMultipartData(
    String uri,
    Map<String, String> body,
    List<MultipartBody> multipartBody, {
    List<MultipartDocument>? multipartDocument,
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    postedFields = body;
    return response;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _StoreService storeService;
  late _StoreController store;
  late _CategoryService categoryService;
  late CategoryController category;

  setUp(() async {
    Get.testMode = true;
    storeService = _StoreService();
    store = _StoreController(storeService);
    categoryService = _CategoryService();
    category = CategoryController(categoryServiceInterface: categoryService);
    Get.put<ProfileController>(_ProfileController());
    Get.put<SplashController>(_SplashController());
    Get.put<CategoryController>(category);
    Get.put<StoreController>(store);
    await category.getMyCategoryList();
    store.setTag('keep-on-failure', isUpdate: false);
  });

  tearDown(() {
    Get.reset();
  });

  for (final int status in [200, 201]) {
    test(
      'item save $status triggers success and refreshes the list once',
      () async {
        storeService.response = Response(
          statusCode: status,
          body: {'message': 'Saved $status'},
        );
        await store.addItem(Item(), true);
        await Future<void>.delayed(Duration.zero);

        expect(store.savedMessages, ['Saved $status']);
        expect(storeService.saveCalls, 1);
        expect(storeService.refreshCalls, 1);
        expect(store.itemList?.single.id, 42);
        expect(store.tagList, isEmpty);
        expect(store.isLoading, isFalse);
      },
    );
  }

  for (final bool isAdd in [true, false]) {
    test(
      'body-less 204 has a safe ${isAdd ? 'create' : 'edit'} message',
      () async {
        storeService.response = const Response(statusCode: 204);
        await store.addItem(Item(), isAdd);
        await Future<void>.delayed(Duration.zero);

        expect(store.savedMessages, [
          isAdd ? 'product_added_successfully' : 'product_updated_successfully',
        ]);
        expect(storeService.refreshCalls, 1);
        expect(store.isLoading, isFalse);
      },
    );
  }

  for (final int status in [422, 500]) {
    test('failed $status never navigates, clears tags, or refreshes', () async {
      storeService.response = Response(
        statusCode: status,
        body: {'message': 'Failed'},
      );
      await store.addItem(Item(), true);

      expect(store.savedMessages, isEmpty);
      expect(storeService.refreshCalls, 0);
      expect(store.tagList, ['keep-on-failure']);
      expect(store.isLoading, isFalse);
    });
  }

  test('a thrown save resets loading and preserves form state', () async {
    storeService.error = StateError('transport failed');
    await expectLater(store.addItem(Item(), true), throwsStateError);
    expect(store.isLoading, isFalse);
    expect(store.savedMessages, isEmpty);
    expect(storeService.refreshCalls, 0);
    expect(store.tagList, ['keep-on-failure']);
  });

  test(
    'a second save tap cannot submit while the first request is pending',
    () async {
      storeService.pending = Completer<Response>();
      final Future<void> first = store.addItem(Item(), true);
      await Future<void>.delayed(Duration.zero);
      expect(store.isLoading, isTrue);
      await store.addItem(Item(), true);
      expect(storeService.saveCalls, 1);
      storeService.pending!.complete(storeService.response);
      await first;
      expect(store.isLoading, isFalse);
    },
  );

  test(
    'transient category failure preserves enabled state but blocks readiness',
    () async {
      categoryService.result = [CategoryModel(id: 7)];
      await category.getMyCategoryList();
      categoryService.result = null;
      await category.getMyCategoryList();
      expect(category.isMyCategoryFeatureEnabled, isTrue);
      expect(category.myCategories?.single.id, 7);
      expect(category.isMyCategoryReady, isFalse);
      expect(category.isMyCategoryLoading, isFalse);

      categoryService.result = [];
      await category.getMyCategoryList();
      expect(category.isMyCategoryReady, isTrue);
    },
  );

  test(
    'only explicit feature-disabled response permits a disabled category state',
    () async {
      categoryService.error = const StoreCategoryFeatureDisabled();
      await category.getMyCategoryList();
      expect(category.isMyCategoryFeatureEnabled, isFalse);
      expect(category.isMyCategoryReady, isTrue);
      expect(category.myCategories, isEmpty);
      expect(category.isMyCategoryLoading, isFalse);
    },
  );

  testWidgets('failed category fetch retries but never posts an item', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    categoryService.result = null;
    await category.getMyCategoryList();
    final int previousCalls = categoryService.calls;
    await store.addItem(Item(), true);
    expect(categoryService.calls, previousCalls + 1);
    expect(storeService.saveCalls, 0);
    expect(store.savedMessages, isEmpty);
    expect(store.isLoading, isFalse);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('known required category cannot be omitted on submit', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    categoryService.result = [CategoryModel(id: 7)];
    await category.getMyCategoryList();
    await store.addItem(Item(), true);
    expect(storeService.saveCalls, 0);
    expect(store.isLoading, isFalse);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    await store.addItem(Item(storeCategoryId: 7), true);
    expect(storeService.saveCalls, 1);
    expect(store.savedMessages, ['Saved']);
  });

  test(
    'category repository distinguishes disabled 403 from other failures',
    () async {
      SharedPreferences.setMockInitialValues({});
      final _ApiClient api = _ApiClient(await SharedPreferences.getInstance());
      final CategoryRepository repository = CategoryRepository(apiClient: api);
      api.response = const Response(
        statusCode: 403,
        body: {
          'errors': [
            {'code': 'disabled', 'message': 'Disabled'},
          ],
        },
      );
      await expectLater(
        repository.getMyCategoryList(),
        throwsA(isA<StoreCategoryFeatureDisabled>()),
      );
      for (final int status in [403, 500]) {
        api.response = Response(
          statusCode: status,
          body: {
            'errors': [
              {'code': 'no-store', 'message': 'Not available'},
            ],
          },
        );
        expect(await repository.getMyCategoryList(), isNull);
      }
      api.response = const Response(statusCode: 200, body: {'data': []});
      expect(await repository.getMyCategoryList(), isEmpty);
    },
  );

  test(
    'selected category ID is never silently dropped due to a failed list',
    () async {
      categoryService.result = null;
      await category.getMyCategoryList();
      SharedPreferences.setMockInitialValues({});
      final _ApiClient api = _ApiClient(await SharedPreferences.getInstance());
      final StoreRepository repository = StoreRepository(apiClient: api);
      final Item item = Item(
        storeCategoryId: 7,
        discountType: 'percent',
        categoryIds: [CategoryIds(id: '3')],
        addOns: [],
        foodVariations: [],
      );
      await repository.addItem(
        item,
        null,
        null,
        [],
        null,
        null,
        true,
        false,
        [],
        {},
        true,
        '',
        '',
        '',
        '',
      );
      expect(api.postedFields?['store_category_id'], '7');
    },
  );

  for (final dynamic legacyId in [null, 0, '0', -1]) {
    test(
      'unassigned category $legacyId stays absent instead of invalid ID zero',
      () {
        final item = Item.fromJson({'id': 42, 'store_category_id': legacyId});
        expect(item.storeCategoryId, isNull);
      },
    );
  }

  test('positive category ID is preserved from numeric or string response', () {
    expect(
      Item.fromJson({'id': 42, 'store_category_id': 7}).storeCategoryId,
      7,
    );
    expect(
      Item.fromJson({'id': 42, 'store_category_id': '7'}).storeCategoryId,
      7,
    );
  });

  test(
    'legacy zero category on an edited item is cleared before submit',
    () async {
      final item = Item(storeCategoryId: 0);
      await store.addItem(item, false);
      expect(item.storeCategoryId, isNull);
      expect(storeService.saveCalls, 1);
      expect(store.savedMessages, ['Saved']);
    },
  );

  for (final initialStock in ['1', '']) {
    test(
      'AI preserves manual stock "$initialStock" and selected VAT',
      () async {
        final aiService = _AiService();
        Get.put<AiController>(AiController(aiServiceInterface: aiService));
        (Get.find<SplashController>() as _SplashController).taxType =
            'product_wise';
        await store.getVatTaxList();
        store.setSelectedVatTax('Explicit vendor tax', 44, 5);
        final stock = TextEditingController(text: initialStock);
        addTearDown(stock.dispose);

        await store.generateAndSetOtherData(
          title: 'Fixture',
          description: 'Fixture',
          stockController: stock,
        );

        expect(stock.text, initialStock);
        expect(store.selectedVatTaxIdList, [44]);
        expect(aiService.requestedStoreId, '20');
      },
    );
  }

  test(
    'AI repository does not fabricate random inventory or max quantity',
    () async {
      SharedPreferences.setMockInitialValues({});
      final api = _ApiClient(await SharedPreferences.getInstance());
      api.response = const Response(
        statusCode: 200,
        body: {
          'priceData': {'unit_price': 10},
        },
      );
      final result = await AiRepository(apiClient: api).generateOtherData(
        title: 'Fixture',
        description: 'Fixture',
        storeId: '20',
        moduleType: 'parcel',
        generateFrom: '',
        moduleId: 5,
      );
      expect(result?.priceData?.totalStock, isNull);
      expect(result?.priceData?.maxOrderQuantity, isNull);
    },
  );
}
