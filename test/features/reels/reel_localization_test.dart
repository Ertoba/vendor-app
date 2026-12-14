import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/reels/reel_presentation.dart';

Map<String, String> _readLanguage(String language) {
  return Map<String, String>.from(
    jsonDecode(File('assets/language/$language.json').readAsStringSync())
        as Map<String, dynamic>,
  );
}

void main() {
  final georgian = _readLanguage('ka');
  final english = _readLanguage('en');

  setUp(() {
    Get.testMode = true;
    Get.addTranslations({'ka': georgian, 'en': english});
    Get.locale = const Locale('ka', 'GE');
  });

  tearDown(() {
    Get.locale = null;
    Get.reset();
  });

  test('Reels static and dynamically selected interface text is Georgian', () {
    const dynamicKeys = [
      'reels', 'all', 'live', 'upcoming', 'expired', 'deactivated',
      'latest', 'most_viewed', 'most_liked', 'oldest',
      'view_reel', 'activate_reel', 'deactivate_reel', 'edit_reel', 'delete_reel',
      'search_reels', 'no_reels_found', 'no_reels_available',
      'short_description', 'reel_id', 'reel_validity', 'upload_date',
      'expired_date', 'always_visible', 'views', 'likes', 'visits',
      'store_visits', 'upload_thumbnail_image', 'upload_a_file',
      'create_reel', 'update_reel', 'reel_schedule_hint', 'select_item',
      'Select_vehicle', 'reel_created_successfully', 'reel_updated_successfully',
      'reel_activated_successfully', 'reel_deactivated_successfully',
      'reel_deleted_successfully',
    ];
    final georgianLetters = RegExp(r'[\u10A0-\u10FF]');
    for (final key in dynamicKeys) {
      expect(key.tr, matches(georgianLetters), reason: key);
    }
    expect('thumbnail_image_format'.trParams({'size': '10'}), contains('10 მბ'));
  });

  test('Georgian dates, counts, upload limits and server feedback', () {
    expect(ReelPresentation.detailDate('2026-12-14T11:00:00Z'), '14.12.2026');
    expect(ReelPresentation.scheduleDate('2026-01-02 00:00:00.000'), '02.01.2026');
    expect(ReelPresentation.count(1240), isNot(contains(RegExp('[KM]'))));
    expect(ReelPresentation.durationUnit('min'), 'წთ');
    expect(ReelPresentation.durationUnit('seconds'), 'წმ');
    expect(ReelPresentation.sizeUnit, 'მბ');
    expect(ReelPresentation.feedback('Reel updated', 'reel_updated_successfully'),
        'რილსი განახლდა');
    expect(ReelPresentation.feedback('ვიდეოს ბმული არასწორია', 'something_went_wrong'),
        'ვიდეოს ბმული არასწორია');
    expect(ReelPresentation.feedback('Invalid media', 'something_went_wrong'),
        'something_went_wrong'.tr);
  });

  test('English labels and existing display retain their behavior', () {
    Get.locale = const Locale('en');
    expect('reels'.tr, 'Reels');
    expect(ReelPresentation.count(1240), '1.2K');
    expect(ReelPresentation.durationUnit('min'), 'min');
    expect(ReelPresentation.sizeUnit, 'MB');
    expect(ReelPresentation.feedback('Invalid media', 'something_went_wrong'),
        'Invalid media');
  });
}
