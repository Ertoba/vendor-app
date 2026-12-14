import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';
import 'package:sixam_mart_store/util/app_constants.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/features/auth/domain/repositories/auth_repository_interface.dart';

class AuthRepository implements AuthRepositoryInterface {
  final ApiClient apiClient;
  final SharedPreferences sharedPreferences;
  final FirebaseMessaging? _messagingOverride;
  final Duration pushRegistrationTimeout;
  AuthRepository({required this.apiClient, required this.sharedPreferences,
    FirebaseMessaging? messaging, this.pushRegistrationTimeout = const Duration(seconds: 10),
  }) : _messagingOverride = messaging;

  FirebaseMessaging get _messaging => _messagingOverride ?? FirebaseMessaging.instance;

  @override
  Future<Response> login(String? email, String password, String type) async {
    return await apiClient.postData(AppConstants.loginUri, {"email": email, "password": password, 'vendor_type': type}, handleError: false);
  }

  @override
  Future<Response> registerRestaurant(Map<String, String> data, XFile? logo, XFile? cover, List<MultipartDocument> tinFiles) async {
    return await apiClient.postMultipartData(AppConstants.restaurantRegisterUri, data, [MultipartBody('logo', logo), MultipartBody('cover_photo', cover)], multipartDocument: tinFiles);
  }

  @override
  Future<Response> updateToken() async {
    final String sessionToken = getUserToken();
    if (sessionToken.isEmpty || !isNotificationActive() || GetPlatform.isWeb) {
      return const Response(statusCode: 204);
    }
    final _PushRegistrationAttempt attempt = _PushRegistrationAttempt(sessionToken);
    try {
      return await _registerDeviceToken(attempt).timeout(pushRegistrationTimeout);
    } catch (_) {
      return const Response(statusCode: 0, statusText: 'push_registration_unavailable');
    } finally {
      // Future.timeout cannot cancel a late Firebase result.
      attempt.expired = true;
    }
  }

  bool _canRegister(_PushRegistrationAttempt attempt) =>
      !attempt.expired && getUserToken() == attempt.sessionToken && isNotificationActive();

  Future<Response> _registerDeviceToken(_PushRegistrationAttempt attempt) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      if (!_canRegister(attempt)) return const Response(statusCode: 204);
      final NotificationSettings settings = await _messaging.requestPermission(
        alert: true, announcement: false, badge: true, carPlay: false,
        criticalAlert: false, provisional: false, sound: true,
      );
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return const Response(statusCode: 204);
      }
      if (!_canRegister(attempt)) return const Response(statusCode: 204);
      // APNs is unavailable for some sideloaded/personal-team installations.
      final String? apnsToken = await _messaging.getAPNSToken();
      if (apnsToken == null || apnsToken.isEmpty || !_canRegister(attempt)) {
        return const Response(statusCode: 204);
      }
    }
    final String? deviceToken = await _messaging.getToken();
    if (deviceToken == null || deviceToken.isEmpty || !_canRegister(attempt)) {
      return const Response(statusCode: 204);
    }
    final Response response = await apiClient.postData(AppConstants.tokenUri, {
      '_method': 'put', 'token': attempt.sessionToken, 'fcm_token': deviceToken,
    }, handleError: false);
    if (ApiClient.isSuccessCode(response.statusCode)) {
      final Set<String> topics = {
        AppConstants.topic, AppConstants.maintenanceModeTopic,
        if (sharedPreferences.getString(AppConstants.zoneTopic)?.isNotEmpty == true)
          sharedPreferences.getString(AppConstants.zoneTopic)!,
      };
      for (final String topic in topics) {
        if (!_canRegister(attempt)) break;
        try {
          await _messaging.subscribeToTopic(topic);
        } catch (_) {
          // Topic registration is best effort; direct-token registration succeeded.
        }
      }
    }
    return response;
  }

  @override
  Future<bool> saveUserToken(String token, String zoneTopic, String type) async {
    if (token.trim().isEmpty) return false;
    final bool zoneSaved = await sharedPreferences.setString(AppConstants.zoneTopic, zoneTopic);
    final bool typeSaved = await sharedPreferences.setString(AppConstants.type, type);
    final bool tokenSaved = await sharedPreferences.setString(AppConstants.token, token);
    if (zoneSaved && typeSaved && tokenSaved) {
      apiClient.updateHeader(token, sharedPreferences.getString(AppConstants.languageCode), null, type);
      return true;
    }
    return false;
  }

  @override
  String getUserToken() {
    return sharedPreferences.getString(AppConstants.token) ?? "";
  }

  @override
  bool isLoggedIn() {
    return getUserToken().trim().isNotEmpty;
  }

  @override
  Future<bool> clearSharedData() async {
    final String oldToken = getUserToken();
    final String? oldTopic = sharedPreferences.getString(AppConstants.zoneTopic);
    final Map<String, String> oldHeaders = Map.of(apiClient.getHeader());
    await sharedPreferences.remove(AppConstants.token);
    await sharedPreferences.remove(AppConstants.userAddress);
    await sharedPreferences.remove(AppConstants.type);
    await sharedPreferences.remove(AppConstants.moduleType);
    apiClient.updateHeader('', sharedPreferences.getString(AppConstants.languageCode), null, '');
    if (!GetPlatform.isWeb && oldToken.isNotEmpty) {
      unawaited(_clearPushRegistration(oldToken, oldTopic, oldHeaders));
    }
    return true;
  }

  Future<void> _clearPushRegistration(String oldToken, String? oldTopic, Map<String, String> oldHeaders) async {
    try {
      await apiClient.postData(AppConstants.tokenUri, {
        '_method': 'put', 'token': oldToken, 'fcm_token': '@',
      }, headers: oldHeaders, handleError: false).timeout(pushRegistrationTimeout);
      if (getUserToken().isEmpty && oldTopic != null && oldTopic.isNotEmpty) {
        await _messaging.unsubscribeFromTopic(oldTopic).timeout(pushRegistrationTimeout);
      }
    } catch (_) {
      // Local sign-out must not wait for Firebase/network cleanup.
    }
  }

  @override
  Future<void> saveUserNumberAndPassword(String number, String password, String type) async {
    try {
      await sharedPreferences.setString(AppConstants.userPassword, password);
      await sharedPreferences.setString(AppConstants.userNumber, number);
      await sharedPreferences.setString(AppConstants.userType, type);
    } catch (e) {
      rethrow;
    }
  }

  @override
  String getUserNumber() {
    return sharedPreferences.getString(AppConstants.userNumber) ?? "";
  }

  @override
  String getUserPassword() {
    return sharedPreferences.getString(AppConstants.userPassword) ?? "";
  }

  @override
  String getUserType() {
    return sharedPreferences.getString(AppConstants.type) ?? "";
  }

  @override
  bool isNotificationActive() {
    return sharedPreferences.getBool(AppConstants.notification) ?? true;
  }

  @override
  Future<void> setNotificationActive(bool isActive) async{
    if(isActive) {
      updateToken();
    }else {
      if(!GetPlatform.isWeb) {
        apiClient.postData(AppConstants.tokenUri, {"_method": "put", "token": getUserToken(), "fcm_token": '@'}, handleError: false);
        FirebaseMessaging.instance.unsubscribeFromTopic(AppConstants.topic);
        FirebaseMessaging.instance.unsubscribeFromTopic(sharedPreferences.getString(AppConstants.zoneTopic)!);
      }
    }
    sharedPreferences.setBool(AppConstants.notification, isActive);
  }

  @override
  Future<bool> clearUserNumberAndPassword() async {
    await sharedPreferences.remove(AppConstants.userType);
    await sharedPreferences.remove(AppConstants.userPassword);
    return await sharedPreferences.remove(AppConstants.userNumber);
  }

  @override
  Future<bool> toggleStoreClosedStatus() async {
    Response response = await apiClient.postData(AppConstants.updateVendorStatusUri, {});
    return (response.statusCode == 200);
  }

  @override
  Future<bool> saveIsStoreRegistration(bool status) async {
    return await sharedPreferences.setBool(AppConstants.isStoreRegister, status);
  }

  @override
  bool getIsStoreRegistration() {
    return sharedPreferences.getBool(AppConstants.isStoreRegister) ?? false;
  }

  @override
  Future<PackageModel?> getPackageList({int? moduleId}) async {
    PackageModel? packageModel;
    final uri = moduleId == null ? AppConstants.restaurantPackagesUri
        : '${AppConstants.restaurantPackagesUri}?module_id=$moduleId';
    Response response = await apiClient.getData(uri);
    if (response.statusCode == 200 && response.body is Map<String, dynamic>) {
      packageModel = PackageModel.fromJson(response.body);
    }
    return packageModel;
  }

  @override
  String getModuleType() {
    return sharedPreferences.getString(AppConstants.moduleType) ?? "";
  }

  @override
  void setModuleType(String type) {
    sharedPreferences.setString(AppConstants.moduleType, type);
  }

  @override
  Future add(value) {
    throw UnimplementedError();
  }

  @override
  Future delete(int? id) {
    throw UnimplementedError();
  }

  @override
  Future get(int? id) {
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body) {
    throw UnimplementedError();
  }

  @override
  Future getList() {
    throw UnimplementedError();
  }

}

class _PushRegistrationAttempt {
  _PushRegistrationAttempt(this.sessionToken);
  final String sessionToken;
  bool expired = false;
}
