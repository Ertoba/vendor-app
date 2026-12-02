import 'package:get/get.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/common/models/response_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:sixam_mart_store/features/coupon/domain/models/coupon_body_model.dart';
import 'package:sixam_mart_store/features/coupon/domain/repositories/coupon_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class CouponRepository implements CouponRepositoryInterface {
  final ApiClient apiClient;
  CouponRepository({required this.apiClient});

  @override
  Future<ResponseModel> addCoupon(Map<String, String?> data) async {
    ResponseModel responseModel;
    Response response = await apiClient.postData(
      AppConstants.addCouponUri,
      data,
      handleError: false,
    );
    if (ApiClient.isSuccessCode(response.statusCode)) {
      responseModel = ResponseModel(true, 'coupon_added_successfully'.tr);
    } else {
      responseModel = ResponseModel(false, response.statusText?.tr);
    }
    return responseModel;
  }

  @override
  Future<ResponseModel> update(Map<String, dynamic> body) async {
    ResponseModel responseModel;
    Response response = await apiClient.postData(
      AppConstants.couponUpdateUri,
      body,
      handleError: false,
    );
    if (ApiClient.isSuccessCode(response.statusCode)) {
      responseModel = ResponseModel(true, 'coupon_updated_successfully'.tr);
    } else {
      responseModel = ResponseModel(false, response.statusText?.tr);
    }
    return responseModel;
  }

  @override
  Future<List<CouponBodyModel>?> getCouponList(int offset) async {
    List<CouponBodyModel>? coupons;
    Response response = await apiClient.getData(
      '${AppConstants.couponListUri}?limit=50&offset=$offset',
    );
    if (ApiClient.isSuccessCode(response.statusCode)) {
      coupons = [];
      response.dataList.forEach((coupon) {
        coupons!.add(CouponBodyModel.fromJson(coupon));
      });
    }
    return coupons;
  }

  @override
  Future<CouponBodyModel?> get(int? id) async {
    CouponBodyModel? couponDetails;
    Response response = await apiClient.getData(
      '${AppConstants.couponDetailsUri}?coupon_id=$id',
    );
    if (ApiClient.isSuccessCode(response.statusCode)) {
      // The official legacy endpoint returns a single-element list; V4.2
      // resources return an object. Preserve both contracts.
      final dynamic payload = response.body is List
          ? (response.body as List).firstOrNull
          : response.contentMap;
      if (payload is Map) {
        couponDetails = CouponBodyModel.fromJson(
          Map<String, dynamic>.from(payload),
        );
      }
    }
    return couponDetails;
  }

  @override
  Future<bool> changeStatus(int? couponId, int status) async {
    bool success = false;
    Response response = await apiClient.postData(
      AppConstants.couponChangeStatusUri,
      {"coupon_id": couponId, "status": status},
    );
    if (ApiClient.isSuccessCode(response.statusCode)) {
      success = true;
      showCustomSnackBar('status_updated'.tr, isError: false);
    }
    return success;
  }

  @override
  Future<ResponseModel> delete(int? id) async {
    ResponseModel responseModel;
    Response response = await apiClient.postData(AppConstants.couponDeleteUri, {
      "coupon_id": id,
    }, handleError: false);
    if (ApiClient.isSuccessCode(response.statusCode)) {
      responseModel = ResponseModel(true, 'coupon_deleted_successfully'.tr);
    } else {
      responseModel = ResponseModel(false, response.statusText?.tr);
    }
    return responseModel;
  }

  @override
  Future add(value) {
    throw UnimplementedError();
  }

  @override
  Future getList() {
    throw UnimplementedError();
  }
}
