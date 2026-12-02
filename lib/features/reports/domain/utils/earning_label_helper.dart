import 'package:get/get.dart';

/// Translate known report labels, never merchant names or transaction IDs.
class EarningLabelHelper {
  static const _aliases = <String, String>{
    'order sales': 'order_sales',
    'tax collected': 'tax_collected',
    'packaging charge': 'packaging_charge',
    'packaging fee': 'packaging_charge',
    'packaging fee collected': 'packaging_charge',
    'commission paid': 'commission_paid',
    'admin commission': 'commission_paid',
    'discount on item': 'discount_on_item',
    'discount on product': 'discount_on_item',
    'coupon discount': 'coupon_contribution',
    'coupon contribution': 'coupon_contribution',
    'free delivery': 'free_delivery',
    'subscription fee': 'subscription_fee',
    'renew subscription': 'renew_subscription',
    'migrate to new plan': 'migrate_to_new_plan',
    'first purchased': 'first_purchased',
    'free trial': 'free_trial',
    'deliveryman referral': 'deliveryman_referral',
    'deliveryman referrer bonus': 'deliveryman_referrer_bonus',
  };

  static String label(String value) {
    final String normalized = value.trim().toLowerCase().replaceAll('_', ' ');
    final String? key = _aliases[normalized];
    if (key == null) return value.tr;
    final translated = key.tr;
    return translated == key ? value : translated;
  }

  static String chartDate(String value) {
    const months = <String, String>{
      'jan': 'january',
      'feb': 'february',
      'mar': 'march',
      'apr': 'april',
      'may': 'may',
      'jun': 'june',
      'jul': 'july',
      'aug': 'august',
      'sep': 'september',
      'oct': 'october',
      'nov': 'november',
      'dec': 'december',
    };
    return value.replaceAllMapped(RegExp(r'\b[A-Za-z]+\b'), (match) {
      final token = match.group(0)!;
      final key =
          months[token.toLowerCase().substring(
            0,
            token.length < 3 ? token.length : 3,
          )];
      if (key == null) return token;
      final translationKey = 'report_month_$key';
      final translated = translationKey.tr;
      return translated == translationKey ? token : translated;
    });
  }
}
