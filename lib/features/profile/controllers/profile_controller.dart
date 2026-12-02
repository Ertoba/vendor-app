import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/profile/domain/models/profile_model.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/features/profile/domain/services/profile_service_interface.dart';

class ProfileController extends GetxController implements GetxService {
  final ProfileServiceInterface profileServiceInterface;
  final Duration profileRequestTimeout;
  ProfileController({required this.profileServiceInterface, this.profileRequestTimeout = const Duration(seconds: 30)});

  ProfileModel? _profileModel;
  ProfileModel? get profileModel => _profileModel;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  XFile? _pickedFile;
  XFile? get pickedFile => _pickedFile;

  ModulePermissionModel? _modulePermissionBody;
  ModulePermissionModel? get modulePermission => _modulePermissionBody;

  bool _trialWidgetNotShow = false;
  bool get trialWidgetNotShow => _trialWidgetNotShow;

  bool _showLowStockWarning = true;
  bool get showLowStockWarning => _showLowStockWarning;

  bool _backgroundNotification = true;
  bool get backgroundNotification => _backgroundNotification;

  bool _isStoreActive = true;
  bool get isStoreActive => _isStoreActive;

  void setStoreStatus(bool value) {
    _isStoreActive = value;
    update();
  }

  void hideLowStockWarning() {
    _showLowStockWarning = !_showLowStockWarning;
  }

  Future<bool> getProfile() async {
    ProfileModel? profileModel;
    try {
      profileModel = await profileServiceInterface.getProfileInfo().timeout(profileRequestTimeout);
    } catch (_) {
      return false;
    }
    final store = profileModel?.stores?.isNotEmpty == true ? profileModel!.stores!.first : null;
    if (store?.module?.id == null || store?.module?.moduleType == null) return false;

    if (profileModel != null) {
      _profileModel = profileModel;

      final store = _profileModel?.stores?.isNotEmpty == true
          ? _profileModel!.stores!.first
          : null;
      final module = store?.module;

      if (module?.id != null && module?.moduleType != null) {
        Get.find<SplashController>().setModule(module!.id, module.moduleType);

        profileServiceInterface.updateHeader(module.id);

        if (module.moduleType == 'ecommerce' &&
            Get.isRegistered<StoreController>()) {
          unawaited(_preloadBrands());
        }
      }

      _allowModulePermission(_profileModel?.roles);
    }

    update();
    return true;
  }

  Future<void> _preloadBrands() async {
    try {
      await Get.find<StoreController>().getBrandList(null).timeout(const Duration(seconds: 5));
    } catch (_) {
      debugPrint('Brand list preload unavailable.');
    }
  }

  Future<bool> updateUserInfo(
    ProfileModel updateUserModel,
    String token,
  ) async {
    _isLoading = true;
    update();
    bool isSuccess = await profileServiceInterface.updateProfile(
      updateUserModel,
      _pickedFile,
      token,
    );
    _isLoading = false;
    if (isSuccess) {
      await getProfile();
      Get.back();
      showCustomSnackBar('profile_updated_successfully'.tr, isError: false);
    }
    update();
    return isSuccess;
  }

  void pickImage() async {
    XFile? picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      _pickedFile = picked;
    }
    update();
  }

  Future deleteVendor() async {
    _isLoading = true;
    update();
    ResponseModel responseModel = await profileServiceInterface.deleteVendor();
    _isLoading = false;
    if (responseModel.isSuccess) {
      showCustomSnackBar(responseModel.message, isError: false);
      Get.find<AuthController>().clearSharedData();
      Get.offAllNamed(RouteHelper.getSignInRoute());
    } else {
      Get.back();
      showCustomSnackBar(responseModel.message, isError: true);
    }
  }

  void _allowModulePermission(List<String>? roles) {
    debugPrint('---permission--->> $roles');
    if (roles != null && roles.isNotEmpty) {
      List<String> module = roles;
      if (kDebugMode) {
        print(module);
      }
      _modulePermissionBody = ModulePermissionModel(
        dashboard: module.contains('dashboard'),
        profile: module.contains('profile'),
        order: module.contains('order'),
        pos: module.contains('pos'),
        item: module.contains('item'),
        addon: module.contains('addon'),
        category: module.contains('category'),
        campaign: module.contains('campaign'),
        coupon: module.contains('coupon'),
        banner: module.contains('banner'),
        advertisement: module.contains('advertisement'),
        advertisementList: module.contains('advertisement_list'),
        deliveryman: module.contains('deliveryman'),
        deliverymanList: module.contains('deliveryman_list'),
        wallet: module.contains('wallet'),
        walletMethod: module.contains('wallet_method'),
        role: module.contains('role'),
        employee: module.contains('employee'),
        expenseReport: module.contains('expense_report'),
        disbursementReport: module.contains('disbursement_report'),
        vatReport: module.contains('vat_report'),
        storeSetup: module.contains('store_setup'),
        notificationSetup: module.contains('notification_setup'),
        myShop: module.contains('my_shop'),
        businessPlan: module.contains('business_plan'),
        reviews: module.contains('reviews'),
        chat: module.contains('chat'),
      );
    } else {
      _modulePermissionBody = ModulePermissionModel(
        dashboard: true,
        profile: true,
        order: true,
        pos: true,
        item: true,
        addon: true,
        category: true,
        campaign: true,
        coupon: true,
        banner: true,
        advertisement: true,
        advertisementList: true,
        deliveryman: true,
        deliverymanList: true,
        wallet: true,
        walletMethod: true,
        role: true,
        employee: true,
        expenseReport: true,
        disbursementReport: true,
        vatReport: true,
        storeSetup: true,
        notificationSetup: true,
        myShop: true,
        businessPlan: true,
        reviews: true,
        chat: true,
      );
    }
  }

  void initData() {
    _pickedFile = null;
  }

  Future<bool> trialWidgetShow({required String route}) async {
    const Set<String> routesToHideWidget = {
      RouteHelper.mySubscription,
      'show-dialog',
      RouteHelper.success,
      RouteHelper.payment,
      RouteHelper.signIn,
    };
    _trialWidgetNotShow = routesToHideWidget.contains(route);
    Future.delayed(const Duration(milliseconds: 500), () {
      update();
    });
    return _trialWidgetNotShow;
  }

  void initTrialWidgetNotShow() {
    _trialWidgetNotShow = false;
  }

  void setBackgroundNotificationActive(bool isActive) {
    _backgroundNotification = isActive;
    update();
  }
}
