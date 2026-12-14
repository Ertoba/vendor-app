import 'package:sixam_mart_store/features/notification/domain/services/vendor_notification_text.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixam_mart_store/api/api_client.dart';
import 'package:sixam_mart_store/features/notification/domain/models/notification_model.dart';
import 'package:sixam_mart_store/features/notification/domain/repositories/notification_repository_interface.dart';
import 'package:sixam_mart_store/util/app_constants.dart';

class NotificationRepository implements NotificationRepositoryInterface {
  final ApiClient apiClient;
  final SharedPreferences sharedPreferences;
  NotificationRepository({required this.apiClient, required this.sharedPreferences});

  @override
  Future<List<NotificationModel>?> getList() async {
    List<NotificationModel>? notificationList;
    Response response = await apiClient.getData(AppConstants.notificationUri);
    if(response.statusCode == 200){
      notificationList = [];
      final dynamic payload = response.body;
      final List<dynamic> notifications = payload is List
          ? payload
          : payload is Map && payload['data'] is List
              ? List<dynamic>.from(payload['data'] as List)
              : <dynamic>[];
      final catalog = await VendorNotificationText.catalogFor(
        Get.locale?.languageCode ?? sharedPreferences.getString(AppConstants.languageCode),
      );
      for (final row in notifications.whereType<Map<String, dynamic>>()) {
        final notification = NotificationModel.fromJson(row);
        final Object? rawData = row['data'];
        final Map? data = rawData is Map ? rawData : null;
        final type = data?['type']?.toString();
        final orderId = data?['order_id']?.toString().trim();
        final hasOrderId = orderId != null && RegExp(r'^[1-9][0-9]*$').hasMatch(orderId);
        notification.title = VendorNotificationText.translate(
          data?['title']?.toString() ?? notification.title, catalog,
          type: type, hasOrderId: hasOrderId,
        );
        notification.description = VendorNotificationText.translate(
          data?['description']?.toString() ?? notification.description, catalog,
          type: type, hasOrderId: hasOrderId,
        );
        notificationList.add(notification);
      }
    }
    return notificationList;
  }

  @override
  void saveSeenNotificationCount(int count) {
    sharedPreferences.setInt(AppConstants.notificationCount, count);
  }

  @override
  int? getSeenNotificationCount() {
    return sharedPreferences.getInt(AppConstants.notificationCount);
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

}
