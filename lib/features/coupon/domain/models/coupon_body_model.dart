import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/helper/data_parser_helper.dart';

class CouponBodyModel {
  int? id;
  String? title;
  String? code;
  String? startDate;
  String? expireDate;
  double? minPurchase;
  double? maxDiscount;
  double? discount;
  String? discountType;
  String? couponType;
  int? limit;
  int? status;
  String? createdAt;
  String? updatedAt;
  dynamic data;
  int? totalUses;
  String? createdBy;
  List<String>? customerId;
  String? slug;
  int? restaurantId;
  List<Translation>? translations;

  CouponBodyModel({
    this.id,
    this.title,
    this.code,
    this.startDate,
    this.expireDate,
    this.minPurchase,
    this.maxDiscount,
    this.discount,
    this.discountType,
    this.couponType,
    this.limit,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.data,
    this.totalUses,
    this.createdBy,
    this.customerId,
    this.slug,
    this.restaurantId,
    this.translations,
  });

  CouponBodyModel.fromJson(Map<String, dynamic> json) {
    id = DataParserHelper.parseInt(json['id'], keepDefaultZero: false);
    title = json['title'];
    code = json['code'];
    startDate = json['start_date'];
    expireDate = json['expire_date'];
    minPurchase = DataParserHelper.parseDouble(json['min_purchase']);
    maxDiscount = DataParserHelper.parseDouble(json['max_discount']);
    discount = DataParserHelper.parseDouble(json['discount']);
    discountType = json['discount_type'];
    couponType = json['coupon_type'];
    limit = DataParserHelper.parseInt(json['limit'], keepDefaultZero: false);
    status = DataParserHelper.parseInt(json['status']);
    createdAt = json['created_at'];
    updatedAt = json['updated_at'];
    data = json['data'];
    totalUses = DataParserHelper.parseInt(json['total_uses']);
    createdBy = json['created_by'];
    customerId = json['customer_id'] is List
        ? (json['customer_id'] as List)
              .map((value) => value.toString())
              .toList()
        : <String>[];
    slug = json['slug'];
    restaurantId = DataParserHelper.parseInt(
      json['store_id'] ?? json['restaurant_id'],
      keepDefaultZero: false,
    );
    if (json['translations'] != null) {
      translations = [];
      json['translations'].forEach((v) {
        translations!.add(Translation.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['title'] = title;
    data['code'] = code;
    data['start_date'] = startDate;
    data['expire_date'] = expireDate;
    data['min_purchase'] = minPurchase;
    data['max_discount'] = maxDiscount;
    data['discount'] = discount;
    data['discount_type'] = discountType;
    data['coupon_type'] = couponType;
    data['limit'] = limit;
    data['status'] = status;
    data['created_at'] = createdAt;
    data['updated_at'] = updatedAt;
    data['data'] = this.data;
    data['total_uses'] = totalUses;
    data['created_by'] = createdBy;
    data['customer_id'] = customerId;
    data['slug'] = slug;
    data['restaurant_id'] = restaurantId;
    if (translations != null) {
      data['translations'] = translations!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}
