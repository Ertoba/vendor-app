import 'dart:async';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/features/coupon/domain/models/coupon_body_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/coupon/domain/services/coupon_service_interface.dart';

class CouponController extends GetxController implements GetxService {
  final CouponServiceInterface couponServiceInterface;
  CouponController({required this.couponServiceInterface});

  int _couponTypeIndex = 0;
  int get couponTypeIndex => _couponTypeIndex;

  int _discountTypeIndex = 0;
  int get discountTypeIndex => _discountTypeIndex;

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  bool listLoadFailed = false;
  bool isListLoading = false;

  List<CouponBodyModel>? _coupons;
  List<CouponBodyModel>? get coupons => _coupons;

  CouponBodyModel? _couponDetails;
  CouponBodyModel? get couponDetails => _couponDetails;

  void setCouponTypeIndex(int index, bool notify) {
    _couponTypeIndex = index;
    if (notify) {
      update();
    }
  }

  void setDiscountTypeIndex(int index, bool notify) {
    _discountTypeIndex = index;
    if (notify) {
      update();
    }
  }

  Future<void> getCouponList() async {
    isListLoading = true;
    listLoadFailed = false;
    update();
    try {
      final List<CouponBodyModel>? coupons = await couponServiceInterface
          .getCouponList(1);
      listLoadFailed = coupons == null;
      if (coupons != null) _coupons = coupons;
    } catch (_) {
      listLoadFailed = true;
    } finally {
      isListLoading = false;
      update();
    }
  }

  Future<CouponBodyModel?> getCouponDetails(int id) async {
    _couponDetails = null;
    CouponBodyModel? couponDetails;
    try {
      couponDetails = await couponServiceInterface.getCouponDetails(id);
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    }
    if (couponDetails != null) {
      _couponDetails = couponDetails;
    }
    update();
    return _couponDetails;
  }

  Future<bool> changeStatus(int? couponId, bool status) async {
    bool success = await couponServiceInterface.changeStatus(
      couponId,
      status ? 1 : 0,
    );
    return success;
  }

  Future<bool> deleteCoupon(int? couponId) async {
    if (_isLoading) return false;
    _isLoading = true;
    update();
    bool success = false;
    try {
      ResponseModel responseModel = await couponServiceInterface.deleteCoupon(
        couponId,
      );
      if (responseModel.isSuccess) {
        success = true;
        onCouponSaved('coupon_deleted_successfully'.tr);
        unawaited(getCouponList());
      } else {
        showCustomSnackBar(responseModel.message, isError: true);
      }
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    } finally {
      _isLoading = false;
      update();
    }
    return success;
  }

  Future<void> addCoupon({
    String? code,
    String? title,
    String? startDate,
    String? expireDate,
    String? discount,
    String? couponType,
    String? discountType,
    String? limit,
    String? maxDiscount,
    String? minPurches,
  }) async {
    if (_isLoading) return;
    _isLoading = true;
    update();
    Map<String, String?> data = {
      "code": code,
      "translations": title,
      "start_date": startDate,
      "expire_date": expireDate,
      "discount": discount != null && discount.isNotEmpty ? discount : '0',
      "coupon_type": couponType,
      "discount_type": discountType,
      "limit": limit,
      "max_discount": maxDiscount,
      "min_purchase": minPurches,
    };

    try {
      ResponseModel responseModel = await couponServiceInterface.addCoupon(
        data,
      );
      if (responseModel.isSuccess) {
        onCouponSaved('coupon_added_successfully'.tr);
        unawaited(getCouponList());
      } else {
        showCustomSnackBar(responseModel.message, isError: true);
      }
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    } finally {
      _isLoading = false;
      update();
    }
  }

  Future<void> updateCoupon({
    String? couponId,
    String? code,
    String? title,
    String? startDate,
    String? expireDate,
    String? discount,
    String? couponType,
    String? discountType,
    String? limit,
    String? maxDiscount,
    String? minPurches,
  }) async {
    if (_isLoading) return;
    _isLoading = true;
    update();
    Map<String, String?> data = {
      "coupon_id": couponId,
      "code": code,
      "translations": title,
      "start_date": startDate,
      "expire_date": expireDate,
      "discount": discount != null && discount.isNotEmpty ? discount : '0',
      "coupon_type": couponType,
      "discount_type": discountType,
      "limit": limit,
      "max_discount": maxDiscount,
      "min_purchase": minPurches,
    };

    try {
      ResponseModel responseModel = await couponServiceInterface.updateCoupon(
        data,
      );
      if (responseModel.isSuccess) {
        onCouponSaved('coupon_updated_successfully'.tr);
        unawaited(getCouponList());
      } else {
        showCustomSnackBar(responseModel.message, isError: true);
      }
    } catch (_) {
      showCustomSnackBar('request_failed'.tr);
    } finally {
      _isLoading = false;
      update();
    }
  }

  void onCouponSaved(String message) {
    Get.back();
    showCustomSnackBar(message, isError: false);
  }
}
