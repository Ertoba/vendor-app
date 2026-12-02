import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:sixam_mart_store/features/auth/domain/services/auth_service_interface.dart';
import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';
import 'package:sixam_mart_store/features/business/screens/subscription_payment_screen.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/profile/controllers/taxi_profile_controller.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';

class AuthService implements AuthServiceInterface {
  final AuthRepositoryInterface authRepositoryInterface;
  final Duration pushRegistrationTimeout;
  AuthService({required this.authRepositoryInterface, this.pushRegistrationTimeout = const Duration(seconds: 10)});

  @override
  Future<Response> login(String? email, String password, String type) async {
    return await authRepositoryInterface.login(email, password, type);
  }

  @override
  Future<Response> registerRestaurant(Map<String, String> data, XFile? logo, XFile? cover, List<MultipartDocument> tinFiles) async {
    return await authRepositoryInterface.registerRestaurant(data, logo, cover, tinFiles);
  }

  @override
  Future<Response> updateToken() async {
    try {
      return await authRepositoryInterface.updateToken().timeout(pushRegistrationTimeout);
    } catch (_) {
      return const Response(statusCode: 0, statusText: 'push_registration_unavailable');
    }
  }

  @override
  Future<bool> saveUserToken(String token, String zoneTopic, String type) async {
    return await authRepositoryInterface.saveUserToken(token, zoneTopic, type);
  }

  @override
  String getUserToken() {
    return authRepositoryInterface.getUserToken();
  }

  @override
  bool isLoggedIn() {
    return authRepositoryInterface.isLoggedIn();
  }

  @override
  Future<bool> clearSharedData() async {
    return await authRepositoryInterface.clearSharedData();
  }

  @override
  Future<void> saveUserNumberAndPassword(String number, String password, String type) async {
    return await authRepositoryInterface.saveUserNumberAndPassword(number, password, type);
  }

  @override
  String getUserNumber() {
    return authRepositoryInterface.getUserNumber();
  }

  @override
  String getUserPassword() {
    return authRepositoryInterface.getUserPassword();
  }

  @override
  String getUserType() {
    return authRepositoryInterface.getUserType();
  }

  @override
  bool isNotificationActive() {
    return authRepositoryInterface.isNotificationActive();
  }

  @override
  Future<void> setNotificationActive(bool isActive) async{
    return await authRepositoryInterface.setNotificationActive(isActive);
  }

  @override
  Future<bool> clearUserNumberAndPassword() async {
    return await authRepositoryInterface.clearUserNumberAndPassword();
  }

  @override
  Future<bool> toggleStoreClosedStatus() async {
    return await authRepositoryInterface.toggleStoreClosedStatus();
  }

  @override
  Future<bool> saveIsStoreRegistration(bool status) async {
    return await authRepositoryInterface.saveIsStoreRegistration(status);
  }

  @override
  bool getIsStoreRegistration() {
    return authRepositoryInterface.getIsStoreRegistration();
  }

  @override
  Future<ResponseModel?> manageLogin(Response response, String type) async {
    if (response.statusCode != 200 || response.body is! Map) {
      return ResponseModel(false, response.statusText);
    }
    final Map<String, dynamic> payload = Response(
      body: ApiClient.unwrapEnvelope(response.body, response.statusCode),
    ).contentMap;
    final String moduleType = payload['module_type'] is String
        ? payload['module_type'] : '';
    final dynamic subscribed = payload['subscribed'];
    if (subscribed != null && subscribed is! Map) {
      return ResponseModel(false, 'something_went_wrong'.tr);
    }
    setModuleType(moduleType);
    if (subscribed is Map && subscribed['package_id'] != null) {
      final dynamic storeId = subscribed['store_id'];
      final dynamic packageId = subscribed['package_id'];
      if (storeId is! int || packageId is! int) {
        return ResponseModel(false, 'something_went_wrong'.tr);
      }
      openSubscriptionPayment(storeId, packageId);
      return ResponseModel(false, 'please_select_payment_method'.tr);
    }

    final dynamic session = subscribed is Map ? subscribed : payload;
    final dynamic token = session['token'];
    if (token is! String || token.trim().isEmpty) {
      return ResponseModel(false, 'something_went_wrong'.tr);
    }
    final String zoneTopic = session['zone_wise_topic'] is String
        ? session['zone_wise_topic'] : '';
    try {
      if (!await saveUserToken(token, zoneTopic, type)) {
        await clearSharedData();
        return ResponseModel(false, 'try_again'.tr);
      }
      final bool profileReady = moduleType == 'rental'
          ? await Get.find<TaxiProfileController>().getProfile()
          : await Get.find<ProfileController>().getProfile();
      if (!profileReady) {
        await clearSharedData();
        return ResponseModel(false, 'try_again'.tr);
      }
    } catch (_) {
      await clearSharedData();
      return ResponseModel(false, 'try_again'.tr);
    }

    // Push registration is optional; a missing APNs/FCM token cannot hold login.
    unawaited(updateToken());
    if (subscribed is Map) {
      openSubscriptionSettings();
      return null;
    }
    return ResponseModel(true, 'successful');
  }

  @protected
  void openSubscriptionSettings() {
    Get.toNamed(RouteHelper.getMySubscriptionRoute(fromNotification: true));
  }

  @protected
  void openSubscriptionPayment(int storeId, int packageId) {
    Get.to(() => SubscriptionPaymentScreen(storeId: storeId, packageId: packageId));
  }

  @override
  Future<PackageModel?> getPackageList({int? moduleId}) async {
    return await authRepositoryInterface.getPackageList(moduleId: moduleId);
  }

  @override
  String getModuleType() {
    return authRepositoryInterface.getModuleType();
  }

  @override
  void setModuleType(String type) {
    authRepositoryInterface.setModuleType(type);
  }

}
