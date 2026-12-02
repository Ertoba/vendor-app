import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/repositories/auth_repository.dart';
import 'package:sixam_mart_store/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:sixam_mart_store/features/auth/domain/services/auth_service.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart'
    as profile;
import 'package:sixam_mart_store/features/profile/domain/services/profile_service_interface.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/profile/domain/models/taxi_profile_model.dart'
    as taxi;
import 'package:sixam_mart_store/features/rental_module/profile/domain/services/taxi_profile_service_interface.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class _AuthRepository implements AuthRepositoryInterface {
  Response loginResponse = const Response(
    statusCode: 200,
    body: {
      'token': 'test-session',
      'zone_wise_topic': 'test-zone',
      'module_type': 'food',
    },
  );
  Completer<Response>? pendingLogin;
  Completer<bool>? pendingSave;
  Completer<Response>? pendingPush;
  Object? loginError;
  Object? pushError;
  bool saveSucceeds = true;
  int loginCalls = 0;
  int saveCalls = 0;
  int pushCalls = 0;
  int clearCalls = 0;
  String token = '';
  String moduleType = '';
  String savedType = '';

  @override
  Future<Response> login(String? email, String password, String type) async {
    loginCalls++;
    if (loginError != null) throw loginError!;
    return pendingLogin?.future ?? loginResponse;
  }

  @override
  Future<bool> saveUserToken(
    String token,
    String zoneTopic,
    String type,
  ) async {
    saveCalls++;
    final bool saved = pendingSave == null
        ? saveSucceeds
        : await pendingSave!.future;
    if (saved) {
      this.token = token;
      savedType = type;
    }
    return saved;
  }

  @override
  Future<Response> updateToken() async {
    pushCalls++;
    if (pushError != null) throw pushError!;
    return pendingPush?.future ?? const Response(statusCode: 200);
  }

  @override
  Future<bool> clearSharedData() async {
    clearCalls++;
    token = '';
    return true;
  }

  @override
  bool isNotificationActive() => true;
  @override
  bool isLoggedIn() => token.isNotEmpty;
  @override
  String getUserToken() => token;
  @override
  void setModuleType(String type) => moduleType = type;
  @override
  String getModuleType() => moduleType;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ProfileService implements ProfileServiceInterface {
  profile.ProfileModel? result = profile.ProfileModel(
    stores: [profile.Store(module: profile.Module(id: 1, moduleType: 'food'))],
    roles: ['order', 'profile'],
  );
  Completer<profile.ProfileModel?>? pending;
  int calls = 0;
  int? headerModuleId;

  @override
  Future<profile.ProfileModel?> getProfileInfo() async {
    calls++;
    return pending?.future ?? result;
  }

  @override
  void updateHeader(int? moduleID) => headerModuleId = moduleID;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TaxiProfileService implements TaxiProfileServiceInterface {
  int calls = 0;
  @override
  Future<taxi.TaxiProfileModel?> getProfileInfo() async {
    calls++;
    return taxi.TaxiProfileModel(
      stores: taxi.Store(module: taxi.Module(id: 2, moduleType: 'rental')),
      roles: ['trip'],
    );
  }

  @override
  void updateHeader(int? moduleID) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SplashController extends SplashController {
  _SplashController() : super(splashServiceInterface: _SplashService());
  @override
  Future<void> setModule(int? moduleID, String? moduleType) async {}
}

class _AuthService extends AuthService {
  _AuthService(_AuthRepository repository)
    : super(authRepositoryInterface: repository);
  int subscriptionRoutes = 0;
  int paymentRoutes = 0;
  @override
  void openSubscriptionSettings() => subscriptionRoutes++;
  @override
  void openSubscriptionPayment(int storeId, int packageId) => paymentRoutes++;
}

class _Settings implements NotificationSettings {
  _Settings(this.authorizationStatus);
  @override
  final AuthorizationStatus authorizationStatus;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Messaging implements FirebaseMessaging {
  AuthorizationStatus permission = AuthorizationStatus.authorized;
  String? apns = 'test-apns';
  String? fcm = 'test-fcm';
  Completer<String?>? pendingToken;
  Completer<NotificationSettings>? pendingPermission;
  bool failToken = false;
  bool failTopics = false;
  bool failPresentation = false;
  int tokenCalls = 0;
  int apnsCalls = 0;
  final List<String> topics = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    switch (invocation.memberName) {
      case #setForegroundNotificationPresentationOptions:
        return failPresentation
            ? Future<void>.error(StateError('unavailable'))
            : Future<void>.value();
      case #requestPermission:
        return pendingPermission?.future ??
            Future<NotificationSettings>.value(_Settings(permission));
      case #getAPNSToken:
        apnsCalls++;
        return Future<String?>.value(apns);
      case #getToken:
        tokenCalls++;
        if (failToken) return Future<String?>.error(StateError('unavailable'));
        return pendingToken?.future ?? Future<String?>.value(fcm);
      case #subscribeToTopic:
        topics.add(invocation.positionalArguments.single as String);
        return failTopics
            ? Future<void>.error(StateError('unavailable'))
            : Future<void>.value();
      case #unsubscribeFromTopic:
        return Future<void>.error(StateError('unavailable'));
    }
    return super.noSuchMethod(invocation);
  }
}

class _ApiClient extends ApiClient {
  _ApiClient(SharedPreferences preferences)
    : super(
        appBaseUrl: 'https://example.invalid',
        sharedPreferences: preferences,
      );
  final List<Map<String, dynamic>> posted = [];
  @override
  Future<Response> postData(
    String uri,
    dynamic body, {
    Map<String, String>? headers,
    bool handleError = true,
  }) async {
    posted.add(Map<String, dynamic>.from(body as Map));
    return const Response(statusCode: 200);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _AuthRepository repository;
  late _AuthService service;
  late AuthController auth;
  late _ProfileService profileService;
  late ProfileController profileController;
  late _TaxiProfileService taxiService;

  setUp(() {
    Get.testMode = true;
    repository = _AuthRepository();
    service = _AuthService(repository);
    auth = AuthController(authServiceInterface: service);
    profileService = _ProfileService();
    profileController = ProfileController(
      profileServiceInterface: profileService,
    );
    taxiService = _TaxiProfileService();
    Get.put<SplashController>(_SplashController());
    Get.put<ProfileController>(profileController);
    Get.put<TaxiProfileController>(
      TaxiProfileController(taxiProfileServiceInterface: taxiService),
    );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    Get.reset();
  });

  testWidgets(
    'valid login completes while optional push is indefinitely pending',
    (tester) async {
      repository.pendingPush = Completer<Response>();
      final result = await auth.login(
        'test@example.invalid',
        'test-password',
        'employee',
      );
      expect(result?.isSuccess, isTrue);
      expect(repository.token, 'test-session');
      expect(profileService.calls, 1);
      expect(profileController.modulePermission?.order, isTrue);
      expect(profileController.modulePermission?.category, isFalse);
      expect(profileService.headerModuleId, 1);
      expect(auth.isLoading, isFalse);
      expect(repository.pushCalls, 1);
      await tester.pump(const Duration(seconds: 11));
      repository.pendingPush!.complete(const Response(statusCode: 200));
      await tester.pump();
    },
  );

  test(
    'push exception cannot reject an authenticated profiled session',
    () async {
      repository.pushError = StateError('optional push failed');
      final result = await auth.login(
        'test@example.invalid',
        'test-password',
        'owner',
      );
      await Future<void>.delayed(Duration.zero);
      expect(result?.isSuccess, isTrue);
      expect(repository.clearCalls, 0);
      expect(auth.isLoading, isFalse);
    },
  );

  test('persistence is awaited before profile, success, and push', () async {
    repository.pendingSave = Completer<bool>();
    final login = auth.login(
      'test@example.invalid',
      'test-password',
      'employee',
    );
    await Future<void>.delayed(Duration.zero);
    expect(auth.isLoading, isTrue);
    expect(profileService.calls, 0);
    expect(repository.pushCalls, 0);
    repository.pendingSave!.complete(true);
    expect((await login)?.isSuccess, isTrue);
    expect(repository.savedType, 'employee');
  });

  test(
    'rejected credentials never save a session or request profile/push',
    () async {
      repository.loginResponse = const Response(
        statusCode: 401,
        statusText: 'Rejected',
      );
      final result = await auth.login(
        'test@example.invalid',
        'test-password',
        'owner',
      );
      expect(result?.isSuccess, isFalse);
      expect(result?.message, 'Rejected');
      expect(repository.saveCalls, 0);
      expect(profileService.calls, 0);
      expect(repository.pushCalls, 0);
      expect(auth.isLoading, isFalse);
    },
  );

  test(
    'backend exception resets login loading without accepting a session',
    () async {
      repository.loginError = StateError('unavailable');
      final result = await auth.login(
        'test@example.invalid',
        'test-password',
        'owner',
      );
      expect(result?.isSuccess, isFalse);
      expect(auth.isLoading, isFalse);
      expect(repository.saveCalls, 0);
    },
  );

  testWidgets(
    'credential-request deadline resets loading and ignores late success',
    (tester) async {
      repository.pendingLogin = Completer<Response>();
      final login = auth.login(
        'test@example.invalid',
        'test-password',
        'owner',
      );
      await tester.pump(const Duration(seconds: 36));
      expect((await login)?.isSuccess, isFalse);
      expect(auth.isLoading, isFalse);
      repository.pendingLogin!.complete(repository.loginResponse);
      await tester.pump();
      expect(repository.saveCalls, 0);
    },
  );

  test(
    'duplicate login tap is ignored while a credential request is pending',
    () async {
      repository.pendingLogin = Completer<Response>();
      final first = auth.login(
        'test@example.invalid',
        'test-password',
        'owner',
      );
      expect(
        await auth.login('test@example.invalid', 'test-password', 'owner'),
        isNull,
      );
      expect(repository.loginCalls, 1);
      repository.pendingLogin!.complete(repository.loginResponse);
      expect((await first)?.isSuccess, isTrue);
    },
  );

  test(
    'failed fresh profile clears persisted token even if cached profile exists',
    () async {
      expect(await profileController.getProfile(), isTrue);
      profileService.result = null;
      final result = await auth.login(
        'test@example.invalid',
        'test-password',
        'owner',
      );
      expect(result?.isSuccess, isFalse);
      expect(repository.token, isEmpty);
      expect(repository.clearCalls, 1);
      expect(repository.pushCalls, 0);
      expect(auth.isLoading, isFalse);
    },
  );

  testWidgets('profile deadline fails closed and cannot apply a late profile', (
    tester,
  ) async {
    profileService.pending = Completer<profile.ProfileModel?>();
    final login = auth.login('test@example.invalid', 'test-password', 'owner');
    await tester.pump();
    await tester.pump(const Duration(seconds: 31));
    expect((await login)?.isSuccess, isFalse);
    expect(repository.token, isEmpty);
    profileService.pending!.complete(profileService.result);
    await tester.pump();
    expect(profileController.profileModel, isNull);
    expect(repository.pushCalls, 0);
  });

  test(
    'invalid token or malformed profile never grants a successful login',
    () async {
      repository.loginResponse = const Response(
        statusCode: 200,
        body: {'token': ''},
      );
      expect(
        (await auth.login(null, 'test-password', 'owner'))?.isSuccess,
        isFalse,
      );
      expect(repository.saveCalls, 0);
      repository.loginResponse = const Response(
        statusCode: 200,
        body: {'token': 'test-session'},
      );
      profileService.result = profile.ProfileModel(stores: []);
      expect(
        (await auth.login(null, 'test-password', 'owner'))?.isSuccess,
        isFalse,
      );
      expect(repository.token, isEmpty);
    },
  );

  test(
    'enveloped login payload preserves token validation and fresh roles',
    () async {
      repository.loginResponse = Response(
        statusCode: 200,
        body: {
          'identical_code': 'default_200',
          'content': repository.loginResponse.body,
        },
      );
      expect(
        (await auth.login(null, 'test-password', 'employee'))?.isSuccess,
        isTrue,
      );
      expect(profileService.calls, 1);
      expect(profileController.modulePermission?.item, isFalse);
    },
  );

  test(
    'rental login loads rental profile and preserves its role restrictions',
    () async {
      repository.loginResponse = const Response(
        statusCode: 200,
        body: {'token': 'test-session', 'module_type': 'rental'},
      );
      expect(
        (await auth.login(null, 'test-password', 'employee'))?.isSuccess,
        isTrue,
      );
      expect(taxiService.calls, 1);
      expect(profileService.calls, 0);
      final rental = Get.find<TaxiProfileController>();
      expect(rental.taxiModulePermission?.trip, isTrue);
      expect(rental.taxiModulePermission?.driver, isFalse);
    },
  );

  test(
    'subscription route waits for fresh profile; payment branch stays unauthenticated',
    () async {
      repository.loginResponse = const Response(
        statusCode: 200,
        body: {
          'module_type': 'food',
          'subscribed': {'token': 'test-session', 'package_id': null},
        },
      );
      expect(await auth.login(null, 'test-password', 'owner'), isNull);
      expect(service.subscriptionRoutes, 1);
      expect(profileService.calls, 1);
      repository.loginResponse = const Response(
        statusCode: 200,
        body: {
          'subscribed': {'store_id': 3, 'package_id': 4},
        },
      );
      final result = await auth.login(null, 'test-password', 'owner');
      expect(result?.isSuccess, isFalse);
      expect(service.paymentRoutes, 1);
      expect(repository.saveCalls, 1);
    },
  );

  group('bounded repository push registration', () {
    late SharedPreferences preferences;
    late _ApiClient api;
    late _Messaging messaging;
    late AuthRepository realRepository;
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        AppConstants.token: 'test-session',
        AppConstants.zoneTopic: 'test-zone',
      });
      preferences = await SharedPreferences.getInstance();
      api = _ApiClient(preferences);
      messaging = _Messaging();
      realRepository = AuthRepository(
        apiClient: api,
        sharedPreferences: preferences,
        messaging: messaging,
      );
    });

    testWidgets(
      'FCM timeout expires the attempt; late SDK success never posts',
      (tester) async {
        messaging.pendingToken = Completer<String?>();
        final update = realRepository.updateToken();
        await tester.pump();
        await tester.pump(const Duration(seconds: 11));
        expect((await update).statusCode, 0);
        messaging.pendingToken!.complete('late-test-fcm');
        await tester.pump();
        expect(api.posted, isEmpty);
        expect(messaging.topics, isEmpty);
      },
    );

    test('new session invalidates a pending old FCM registration', () async {
      messaging.pendingToken = Completer<String?>();
      final update = realRepository.updateToken();
      await realRepository.saveUserToken(
        'new-test-session',
        'new-test-zone',
        'owner',
      );
      messaging.pendingToken!.complete('old-test-fcm');
      await update;
      expect(api.posted, isEmpty);
      expect(messaging.topics, isEmpty);
    });

    test(
      'missing or failed FCM does not send a null token to the backend',
      () async {
        messaging.fcm = null;
        expect((await realRepository.updateToken()).statusCode, 204);
        messaging.failToken = true;
        expect((await realRepository.updateToken()).statusCode, 0);
        expect(api.posted, isEmpty);
      },
    );

    test('iOS APNs readiness and permission gate FCM access', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      messaging.apns = null;
      expect((await realRepository.updateToken()).statusCode, 204);
      expect(messaging.tokenCalls, 0);
      messaging.permission = AuthorizationStatus.denied;
      expect((await realRepository.updateToken()).statusCode, 204);
      expect(messaging.apnsCalls, 1);
      expect(api.posted, isEmpty);
    });

    testWidgets('iOS permission timeout cannot resume registration later', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        messaging.pendingPermission = Completer<NotificationSettings>();
        final update = realRepository.updateToken();
        await tester.pump();
        await tester.pump(const Duration(seconds: 11));
        expect((await update).statusCode, 0);
        messaging.pendingPermission!.complete(
          _Settings(AuthorizationStatus.authorized),
        );
        await tester.pump();
        expect(messaging.apnsCalls, 0);
        expect(messaging.tokenCalls, 0);
        expect(api.posted, isEmpty);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    test(
      'presentation/topic failures are contained and direct token sync survives',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        messaging.failPresentation = true;
        expect((await realRepository.updateToken()).statusCode, 0);
        messaging.failPresentation = false;
        messaging.permission = AuthorizationStatus.provisional;
        messaging.failTopics = true;
        expect((await realRepository.updateToken()).statusCode, 200);
        expect(api.posted.single['fcm_token'], 'test-fcm');
        expect(messaging.topics, contains('test-zone'));
      },
    );

    test(
      'local sign-out is complete despite optional Firebase cleanup failure',
      () async {
        expect(await realRepository.clearSharedData(), isTrue);
        expect(realRepository.isLoggedIn(), isFalse);
        expect(api.getHeader()['Authorization'], 'Bearer ');
        await Future<void>.delayed(Duration.zero);
      },
    );

    test('auth diagnostics identify sensitive request/response endpoints', () {
      expect(ApiClient.isSensitiveEndpoint(AppConstants.loginUri), isTrue);
      expect(ApiClient.isSensitiveEndpoint(AppConstants.tokenUri), isTrue);
      expect(
        ApiClient.isSensitiveEndpoint(AppConstants.restaurantRegisterUri),
        isTrue,
      );
      expect(
        ApiClient.isSensitiveEndpoint('/api/v1/vendor/item/store'),
        isFalse,
      );
    });
  });
}
