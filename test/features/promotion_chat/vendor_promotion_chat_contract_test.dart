import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/config_model.dart' as config;
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/advertisement/controllers/advertisement_controller.dart';
import 'package:sixam_mart_store/features/advertisement/domain/services/advertisement_service_interface.dart';
import 'package:sixam_mart_store/features/advertisement/models/advertisement_model.dart';
import 'package:sixam_mart_store/features/banner/controllers/banner_controller.dart';
import 'package:sixam_mart_store/features/banner/domain/models/store_banner_list_model.dart';
import 'package:sixam_mart_store/features/banner/domain/repositories/banner_repository.dart';
import 'package:sixam_mart_store/features/banner/domain/services/banner_service_interface.dart';
import 'package:sixam_mart_store/features/chat/controllers/chat_controller.dart';
import 'package:sixam_mart_store/features/chat/domain/models/conversation_model.dart';
import 'package:sixam_mart_store/features/chat/domain/models/message_model.dart';
import 'package:sixam_mart_store/features/chat/domain/repositories/chat_repository.dart';
import 'package:sixam_mart_store/features/chat/domain/repositories/chat_repository_interface.dart';
import 'package:sixam_mart_store/features/chat/domain/services/chat_service.dart';
import 'package:sixam_mart_store/features/chat/domain/services/chat_service_interface.dart';
import 'package:sixam_mart_store/features/coupon/controllers/coupon_controller.dart';
import 'package:sixam_mart_store/features/coupon/domain/models/coupon_body_model.dart';
import 'package:sixam_mart_store/features/coupon/domain/repositories/coupon_repository.dart';
import 'package:sixam_mart_store/features/coupon/domain/services/coupon_service_interface.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_body_model.dart';
import 'package:sixam_mart_store/features/reports/domain/utils/earning_label_helper.dart';

class _Api extends ApiClient {
  _Api(SharedPreferences preferences)
    : super(
        appBaseUrl: 'https://example.invalid',
        sharedPreferences: preferences,
      );
  Response response = const Response(statusCode: 200, body: {});
  String? lastUri;
  @override
  Future<Response> getData(
    String uri, {
    Map<String, dynamic>? query,
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    lastUri = uri;
    return response;
  }

  @override
  Future<Response> postData(
    String uri,
    dynamic body, {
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
  }) async => response;
}

class _Banners implements BannerServiceInterface {
  int saves = 0;
  int loads = 0;
  Completer<bool>? pending;
  Completer<List<StoreBannerListModel>?>? pendingRead;
  bool failRead = false;
  @override
  Future<bool> addBanner({
    required StoreBannerListModel? banner,
    required XFile image,
  }) {
    saves++;
    return pending?.future ?? Future.value(true);
  }

  @override
  Future<List<StoreBannerListModel>?> getBannerList() async {
    loads++;
    if (pendingRead != null) return pendingRead!.future;
    if (failRead) throw StateError('fixture');
    return [StoreBannerListModel(id: 1)];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BannerController extends BannerController {
  _BannerController(_Banners service) : super(bannerServiceInterface: service);
  int successes = 0;
  @override
  void onBannerSaved(String message) {
    successes++;
  }
}

class _Coupons implements CouponServiceInterface {
  Completer<ResponseModel>? pending;
  int saves = 0;
  bool failRead = false;
  Completer<List<CouponBodyModel>?>? pendingRead;
  @override
  Future<ResponseModel> addCoupon(Map<String, String?> data) {
    saves++;
    return pending?.future ?? Future.value(ResponseModel(true, 'Created'));
  }

  @override
  Future<List<CouponBodyModel>?> getCouponList(int offset) async {
    if (pendingRead != null) return pendingRead!.future;
    if (failRead) throw StateError('fixture');
    return [CouponBodyModel(id: 9)];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CouponController extends CouponController {
  _CouponController(_Coupons service) : super(couponServiceInterface: service);
  int successes = 0;
  @override
  void onCouponSaved(String message) {
    successes++;
  }
}

class _ChatRepository implements ChatRepositoryInterface {
  int reads = 0;
  int? thread;
  @override
  Future<MessageModel?> getMessages(
    int offset,
    int? userId,
    String userType,
    int? conversationID,
  ) async {
    reads++;
    thread = conversationID;
    return MessageModel(messages: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Chats implements ChatServiceInterface {
  bool failRead = true;
  @override
  Future<MessageModel?> processGetMessage(
    int offset,
    NotificationBodyModel notificationBody,
    int? conversationID,
  ) async {
    if (failRead) throw StateError('fixture');
    return MessageModel(
      messages: [],
      conversation: Conversation(
        sender: User(id: 1),
        receiver: User(id: 2),
        receiverType: 'customer',
      ),
    );
  }

  @override
  Future<ConversationsModel?> getConversationList(int offset) async {
    if (failRead) throw StateError('fixture');
    return ConversationsModel(conversations: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Advertisements implements AdvertisementServiceInterface {
  int copies = 0;
  bool failRead = false;
  Completer<Response>? pending;
  Completer<AdvertisementModel?>? pendingRead;
  @override
  Future<Response> copyAddAdvertisement(
    Map<String, String> body,
    List<MultipartBody> selectedFiles,
  ) {
    copies++;
    return pending?.future ?? Future.value(const Response(statusCode: 201));
  }

  @override
  Future<AdvertisementModel?> getAdvertisementList(
    String offset,
    String type,
  ) async {
    if (pendingRead != null) return pendingRead!.future;
    if (failRead) throw StateError('fixture');
    return AdvertisementModel(adds: [], totalSize: 0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AdvertisementController extends AdvertisementController {
  _AdvertisementController(_Advertisements service)
    : super(advertisementServiceInterface: service);
  int successes = 0;
  @override
  void onAdvertisementSaved() {
    successes++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Api api;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    api = _Api(await SharedPreferences.getInstance());
  });
  tearDown(() {
    Get.reset();
  });

  for (final status in [200, 201, 204]) {
    test(
      'banner and coupon create accept HTTP $status without raw English message',
      () async {
        api.response = Response(
          statusCode: status,
          body: {'message': 'Created'},
        );
        expect(
          await BannerRepository(
            apiClient: api,
          ).addBanner(banner: StoreBannerListModel(), image: XFile('unused')),
          isTrue,
        );
        final result = await CouponRepository(apiClient: api).addCoupon({});
        expect(result.isSuccess, isTrue);
        expect(result.message, isNot('Created'));
      },
    );
  }

  test('coupon decimal values and decoded nullable audience are safe', () {
    final coupon = CouponBodyModel.fromJson({
      'id': '9',
      'discount': '12.75',
      'min_purchase': 1.5,
      'max_discount': '22.50',
      'data': <String>[],
      'customer_id': null,
      'limit': '4',
      'status': 1,
    });
    expect(coupon.discount, 12.75);
    expect(coupon.minPurchase, 1.5);
    expect(coupon.maxDiscount, 22.5);
    expect(coupon.customerId, isEmpty);
    expect(coupon.data, isEmpty);
  });

  test('coupon list and legacy detail both retain decimal money', () async {
    final row = {
      'id': 3,
      'discount': 2.75,
      'customer_id': ['all'],
      'data': '',
    };
    final repository = CouponRepository(apiClient: api);
    api.response = Response(
      statusCode: 200,
      body: {
        'data': [row],
        'pagination': {'total': 1},
      },
    );
    expect((await repository.getCouponList(1))!.single.discount, 2.75);
    api.response = Response(statusCode: 200, body: [row]);
    expect((await repository.get(3))!.id, 3);
  });

  test('banner resource numeric booleans do not throw', () {
    final banner = StoreBannerListModel.fromJson({
      'id': 1,
      'status': 1,
      'featured': 0,
    });
    expect(banner.status, isTrue);
    expect(banner.featured, isFalse);
  });

  test(
    'banner pending duplicate tap creates once and refreshes once',
    () async {
      final service = _Banners()..pending = Completer<bool>();
      final controller = _BannerController(service);
      final pending = controller.addBanner(
        banner: StoreBannerListModel(),
        image: XFile('unused'),
      );
      await controller.addBanner(
        banner: StoreBannerListModel(),
        image: XFile('unused'),
      );
      expect(service.saves, 1);
      service.pending!.complete(true);
      await pending;
      await Future<void>.delayed(Duration.zero);
      expect(service.loads, 1);
      expect(controller.successes, 1);
      expect(controller.isLoading, isFalse);
    },
  );

  test('banner failed refresh terminates and can be retried', () async {
    final service = _Banners()..failRead = true;
    final controller = _BannerController(service);
    await controller.getBannerList();
    expect(controller.listLoadFailed, isTrue);
    expect(controller.isLoading, isFalse);
    service.failRead = false;
    await controller.getBannerList();
    expect(controller.listLoadFailed, isFalse);
    expect(controller.storeBannerList, hasLength(1));
  });

  test(
    'saved banner returns feedback without waiting for optional list read',
    () async {
      final service = _Banners()
        ..pendingRead = Completer<List<StoreBannerListModel>?>();
      final controller = _BannerController(service);
      await controller.addBanner(
        banner: StoreBannerListModel(),
        image: XFile('unused'),
      );
      expect(controller.successes, 1);
      expect(service.pendingRead!.isCompleted, isFalse);
      service.pendingRead!.complete([]);
      await Future<void>.delayed(Duration.zero);
    },
  );

  test('coupon pending duplicate tap creates once and refreshes', () async {
    final service = _Coupons()..pending = Completer<ResponseModel>();
    final controller = _CouponController(service);
    final pending = controller.addCoupon(code: 'fixture');
    await controller.addCoupon(code: 'fixture');
    expect(service.saves, 1);
    service.pending!.complete(ResponseModel(true, 'Created'));
    await pending;
      await Future<void>.delayed(Duration.zero);
    expect(controller.successes, 1);
    expect(controller.coupons!.single.id, 9);
    expect(controller.isLoading, isFalse);
  });

  test('coupon list errors end spinner and retry loads actual list', () async {
    final service = _Coupons()..failRead = true;
    final controller = _CouponController(service);
    await controller.getCouponList();
    expect(controller.listLoadFailed, isTrue);
    expect(controller.isListLoading, isFalse);
    service.failRead = false;
    await controller.getCouponList();
    expect(controller.listLoadFailed, isFalse);
    expect(controller.coupons, hasLength(1));
  });

  test(
    'saved coupon returns feedback without waiting for optional list read',
    () async {
      final service = _Coupons()
        ..pendingRead = Completer<List<CouponBodyModel>?>();
      final controller = _CouponController(service);
      await controller.addCoupon(code: 'fixture');
      expect(controller.successes, 1);
      expect(controller.isLoading, isFalse);
      expect(service.pendingRead!.isCompleted, isFalse);
      service.pendingRead!.complete([]);
      await Future<void>.delayed(Duration.zero);
    },
  );

  test(
    'existing chat thread loads despite vendor notification and absent owner IDs',
    () async {
      final repository = _ChatRepository();
      final service = ChatService(chatRepositoryInterface: repository);
      expect(
        await service.processGetMessage(
          1,
          NotificationBodyModel(type: 'vendor'),
          45,
        ),
        isNotNull,
      );
      expect(repository.thread, 45);
      expect(repository.reads, 1);
    },
  );

  test('chat empty new resource is a successful empty thread', () async {
    api.response = const Response(
      statusCode: 200,
      body: {
        'data': [],
        'conversation': null,
        'status': false,
        'pagination': {'total': 0, 'current_page': 1, 'per_page': 10},
      },
    );
    final model = await ChatRepository(
      apiClient: api,
      sharedPreferences: await SharedPreferences.getInstance(),
    ).getMessages(1, null, 'user', 3);
    expect(model!.messages, isEmpty);
    expect(model.offset, 1);
  });

  test('chat send201 and nullable attachments parse safely', () async {
    api.response = const Response(
      statusCode: 201,
      body: {
        'data': [
          {'id': '4', 'sender_id': '2', 'is_seen': '0', 'file_full_url': null},
        ],
        'status': true,
      },
    );
    final model = await ChatRepository(
      apiClient: api,
      sharedPreferences: await SharedPreferences.getInstance(),
    ).sendMessage('fixture', [], 1, null, 'customer');
    expect(model!.messages!.single.id, 4);
    expect(model.messages!.single.filesFullUrl, isEmpty);
  });

  test(
    'chat failed load is retryable without optional profile dependency',
    () async {
      final service = _Chats();
      final controller = ChatController(chatServiceInterface: service);
      await controller.getMessages(
        1,
        NotificationBodyModel(type: 'vendor'),
        null,
        7,
        firstLoad: true,
      );
      expect(controller.messagesLoadFailed, isTrue);
      service.failRead = false;
      await controller.getMessages(
        1,
        NotificationBodyModel(type: 'vendor'),
        null,
        7,
        firstLoad: true,
      );
      expect(controller.messagesLoadFailed, isFalse);
      expect(controller.messageModel, isNotNull);
    },
  );

  test('conversation list error terminates and retry succeeds', () async {
    final service = _Chats();
    final controller = ChatController(chatServiceInterface: service);
    await controller.getConversationList(1);
    expect(controller.conversationsLoadFailed, isTrue);
    service.failRead = false;
    await controller.getConversationList(1);
    expect(controller.conversationsLoadFailed, isFalse);
    expect(controller.conversationModel!.conversations, isEmpty);
  });

  test(
    'advertisement201 is successful and pending copy cannot duplicate',
    () async {
      final service = _Advertisements()..pending = Completer<Response>();
      final controller = _AdvertisementController(service)
        ..dateTimeRange = DateTimeRange(
          start: DateTime(2026, 12, 3),
          end: DateTime(2026, 12, 5),
        );
      final title = TextEditingController(text: 'fixture');
      final description = TextEditingController(text: 'fixture');
      Future<void> submit() => controller.copyAddAdvertisement(
        adsId: 1,
        titleController: [title],
        descriptionController: [description],
        languageList: [config.Language(key: 'en', value: 'English')],
      );
      final pending = submit();
      await submit();
      expect(service.copies, 1);
      service.pending!.complete(const Response(statusCode: 201));
      await pending;
      expect(controller.successes, 1);
      expect(controller.isLoading, isFalse);
      title.dispose();
      description.dispose();
    },
  );

  test('advertisement failed list can retry same first page', () async {
    final service = _Advertisements()..failRead = true;
    final controller = _AdvertisementController(service);
    await controller.getAdvertisementList('1', 'all');
    expect(controller.listLoadFailed, isTrue);
    expect(controller.isLoading, isFalse);
    service.failRead = false;
    await controller.getAdvertisementList('1', 'all');
    expect(controller.listLoadFailed, isFalse);
    expect(controller.advertisementList, isEmpty);
  });

  test(
    'saved advertisement returns feedback without waiting for optional list read',
    () async {
      final service = _Advertisements()
        ..pendingRead = Completer<AdvertisementModel?>();
      final controller = _AdvertisementController(service)
        ..dateTimeRange = DateTimeRange(
          start: DateTime(2026, 12, 3),
          end: DateTime(2026, 12, 5),
        );
      final title = TextEditingController(text: 'fixture');
      final description = TextEditingController(text: 'fixture');
      await controller.copyAddAdvertisement(
        adsId: 1,
        titleController: [title],
        descriptionController: [description],
        languageList: [config.Language(key: 'en', value: 'English')],
      );
      expect(controller.successes, 1);
      expect(service.pendingRead!.isCompleted, isFalse);
      service.pendingRead!.complete(AdvertisementModel(adds: [], totalSize: 0));
      await Future<void>.delayed(Duration.zero);
      title.dispose();
      description.dispose();
    },
  );

  test('report labels translate known enums without changing merchant/IDs', () {
    Get.addTranslations({
      'ka_GE': {'commission_paid': 'საკომისიო', 'report_month_december': 'დეკ'},
    });
    Get.locale = const Locale('ka', 'GE');
    expect(EarningLabelHelper.label('Commission Paid'), 'საკომისიო');
    expect(EarningLabelHelper.label('MILI #ORD 42'), 'MILI #ORD 42');
    expect(EarningLabelHelper.chartDate('02 Dec 2026'), '02 დეკ 2026');
  });
}
