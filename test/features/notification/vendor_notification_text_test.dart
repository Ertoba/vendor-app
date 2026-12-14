import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/notification/domain/services/vendor_notification_text.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Georgian vendor order copy localizes while retaining its order ID', () async {
    final catalog = await VendorNotificationText.catalogFor('ka-GE');
    String? render(String text, [String? type = 'order_status']) =>
        VendorNotificationText.translate(text, catalog, type: type);
    expect(render('100062 order is picked up'), '100062 · შეკვეთა აღებულია');
    expect(render('#100062: Order is picked up!'), '#100062 · შეკვეთა აღებულია');
    expect(render('Order notification', 'new_order'), 'შეკვეთის შეტყობინება');
    expect(render('New order alert, confirm to proceed', 'new_order'),
        'ახალი შეკვეთაა. გასაგრძელებლად დაადასტურეთ.');
    expect(render('Rejected order', 'order_rejected'), 'შეკვეთა უარყოფილია');
    expect(render('შეკვეთა დადასტურებულია'), 'შეკვეთა დადასტურებულია');
    expect(render('Order notification', 'push_notification'), 'Order notification');
    expect(render('Your subscription has been canceled', 'subscription'), 'თქვენი გამოწერა გაუქმდა.');
  });

  test('other locales do not change stored copy', () async {
    final catalog = await VendorNotificationText.catalogFor('en-US');
    expect(VendorNotificationText.translate('Order notification', catalog, type: 'order_status'),
        'Order notification');
  });
}
