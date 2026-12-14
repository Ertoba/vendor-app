import 'dart:convert';

import 'package:flutter/services.dart';

/// Read-side compatibility for notifications saved before localization.
class VendorNotificationText {
  static Future<Map<String, dynamic>>? _catalog;

  static bool usesGeorgian(String? locale) => locale != null &&
      locale.toLowerCase().split(RegExp(r'[-_]')).first == 'ka';

  static Future<Map<String, dynamic>> catalogFor(String? locale) => usesGeorgian(locale)
      ? (_catalog ??= _load())
      : Future.value(const <String, dynamic>{});

  static Future<Map<String, dynamic>> _load() async {
    try {
      return Map<String, dynamic>.from(jsonDecode(
        await rootBundle.loadString('assets/json/vendor_notification_ka.json'),
      ) as Map);
    } catch (_) {
      // Localization data must never prevent loading or displaying the feed.
      return const {};
    }
  }

  static String? translate(
    String? text, Map<String, dynamic> catalog, {
    required String? type,
    bool hasOrderId = false,
  }) {
    if (text == null || catalog.isEmpty) return text;
    final isOrder = (catalog['orderTypes'] as List?)?.contains(type) == true ||
        ((type == null || type.isEmpty) && hasOrderId);
    final Map? phrases = isOrder ? catalog['order'] as Map? : (catalog['system'] as Map?)?[type] as Map?;
    if (phrases == null) return text;

    final normalized = _normalize(text);
    final exact = phrases[normalized] as String?;
    if (exact != null) return exact;

    if (isOrder) {
      final match = RegExp(r'^(#?[0-9]+)(?:\s*[:–—-]\s*|\s+)(.+)$').firstMatch(text.trim());
      final status = match == null ? null : phrases[_normalize(match[2]!)] as String?;
      if (match != null && status != null) return '${match[1]} · $status';
    } else if (type == 'bundle' || type == 'zone') {
      final colon = text.indexOf(':');
      if (colon > 0) {
        final lead = phrases[_normalize(text.substring(0, colon))] as String?;
        if (lead != null) return '$lead:${text.substring(colon + 1)}';
      }
    }

    return text;
  }

  static String _normalize(String text) => text.trim().toLowerCase()
      .replaceAll(RegExp(r'[.!?]+$'), '')
      .replaceAll(RegExp(r'\s+'), ' ');
}
