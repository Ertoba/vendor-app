import 'dart:async';
import 'package:sixam_mart_store/features/banner/domain/models/store_banner_list_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sixam_mart_store/features/banner/domain/services/banner_service_interface.dart';

class BannerController extends GetxController implements GetxService {
  final BannerServiceInterface bannerServiceInterface;
  BannerController({required this.bannerServiceInterface});

  List<StoreBannerListModel>? _storeBannerList;
  List<StoreBannerListModel>? get storeBannerList => _storeBannerList;

  bool _isLoading = false;
  bool _isSaving = false;
  bool get isLoading => _isLoading || _isSaving;
  bool listLoadFailed = false;

  StoreBannerListModel? _storeBannerDetails;
  StoreBannerListModel? get storeBannerDetails => _storeBannerDetails;

  Future<void> addBanner({
    required StoreBannerListModel? banner,
    required XFile image,
  }) async {
    if (_isSaving) return;
    _isSaving = true;
    update();
    try {
      final bool isSuccess = await bannerServiceInterface.addBanner(
        banner: banner,
        image: image,
      );
      if (isSuccess) {
        onBannerSaved('banner_added_successfully'.tr);
        unawaited(getBannerList());
      }
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    } finally {
      _isSaving = false;
      update();
    }
  }

  void onBannerSaved(String message) {
    Get.back();
    showCustomSnackBar(message, isError: false);
  }

  Future<void> getBannerList() async {
    _isLoading = true;
    update();
    listLoadFailed = false;
    try {
      final List<StoreBannerListModel>? banners = await bannerServiceInterface
          .getBannerList();
      listLoadFailed = banners == null;
      if (banners != null) _storeBannerList = banners;
    } catch (_) {
      listLoadFailed = true;
    } finally {
      _isLoading = false;
      update();
    }
  }

  Future<void> deleteBanner(int? bannerID) async {
    if (_isSaving) return;
    _isSaving = true;
    update();
    try {
      bool isSuccess = await bannerServiceInterface.deleteBanner(bannerID);
      if (isSuccess) {
        onBannerSaved('banner_deleted_successfully'.tr);
        unawaited(getBannerList());
      }
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    } finally {
      _isSaving = false;
      update();
    }
  }

  Future<void> updateBanner({
    required StoreBannerListModel? banner,
    required XFile? image,
  }) async {
    if (_isSaving) return;
    _isSaving = true;
    update();
    try {
      bool isSuccess = await bannerServiceInterface.updateBanner(
        banner: banner,
        image: image,
      );
      if (isSuccess) {
        onBannerSaved('banner_updated_successfully'.tr);
        unawaited(getBannerList());
      }
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    } finally {
      _isSaving = false;
      update();
    }
  }

  Future<StoreBannerListModel?> getBannerDetails(int id) async {
    _storeBannerDetails = null;
    StoreBannerListModel? storeBannerDetails;
    try {
      storeBannerDetails = await bannerServiceInterface.getBannerDetails(id);
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    }
    if (storeBannerDetails != null) {
      _storeBannerDetails = storeBannerDetails;
    }
    update();
    return _storeBannerDetails;
  }
}
