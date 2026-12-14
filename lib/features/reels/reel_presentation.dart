import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:sixam_mart_store/helper/date_converter_helper.dart';

/// Presentation-only formatting. Leave persisted dates, status and sort keys intact.
abstract final class ReelPresentation {
  static bool get isGeorgian => Get.locale?.languageCode == 'ka';

  static String count(int count) {
    if (isGeorgian) {
      return NumberFormat.decimalPattern('ka').format(count);
    }
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  static String detailDate(String raw) {
    if (isGeorgian) {
      return DateFormat('dd.MM.yyyy').format(
        DateFormat('yyyy-MM-dd').parse(raw),
      );
    }
    return DateConverterHelper.convertDateToDate(raw);
  }

  static String scheduleDate(String raw) {
    if (isGeorgian) {
      return detailDate(raw);
    }
    return DateConverterHelper.stringToMDY(raw);
  }

  static String get sizeUnit => isGeorgian ? 'მბ' : 'MB';

  static String durationUnit(String raw) {
    if (!isGeorgian) {
      return raw;
    }
    return switch (raw.trim().toLowerCase()) {
      'min' || 'minute' || 'minutes' => 'წთ',
      'sec' || 'second' || 'seconds' => 'წმ',
      'hour' || 'hours' || 'hr' || 'h' => 'სთ',
      _ => raw,
    };
  }

  static String feedback(dynamic serverMessage, String fallbackKey) {
    if (serverMessage is String && serverMessage.trim().isNotEmpty) {
      if (!isGeorgian) {
        return serverMessage;
      }
      final String translated = serverMessage.tr;
      // Backend translations may contain numbers and filenames; keep them.
      if (RegExp(r'[\u10A0-\u10FF]').hasMatch(translated)) {
        return translated;
      }
    }
    return fallbackKey.tr;
  }
}
