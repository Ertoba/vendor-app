import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/models/config_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_drop_down_button.dart.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_time_picker_widget.dart';
import 'package:sixam_mart_store/common/widgets/label_widget.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/splash/domain/services/splash_service_interface.dart';
import 'package:sixam_mart_store/features/store/controllers/store_controller.dart';
import 'package:sixam_mart_store/features/store/domain/services/store_service_interface.dart';
import 'package:sixam_mart_store/features/store/widgets/add_item_adaptive_layout.dart';
import 'package:sixam_mart_store/features/store/widgets/add_item_section_header_widget.dart';
import 'package:sixam_mart_store/features/store/widgets/meta_seo_item_widget.dart';
import 'package:sixam_mart_store/features/store/widgets/video_upload_widget.dart';

class _UnusedSplashService implements SplashServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedStoreService implements StoreServiceInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FixtureSplashController extends SplashController {
  _FixtureSplashController() : super(splashServiceInterface: _UnusedSplashService());

  @override
  ConfigModel get configModel => ConfigModel.fromJson(<String, dynamic>{});
}

void main() {
  late Map<String, String> ka;
  Locale? previousLocale;

  setUpAll(() async {
    final decoded = jsonDecode(await File('assets/language/ka.json').readAsString()) as Map<String, dynamic>;
    ka = decoded.map((key, value) => MapEntry(key, value.toString()));
  });

  setUp(() {
    previousLocale = Get.locale;
    Get.testMode = true;
    Get.addTranslations({'ka_GE': ka});
    Get.locale = const Locale('ka', 'GE');
    Get.put<SplashController>(_FixtureSplashController());
  });

  tearDown(() {
    Get.reset();
    Get.clearTranslations();
    Get.locale = previousLocale;
  });

  Future<void> mount(WidgetTester tester, Widget child, {double width = 320, double scale = 1.5, TextDirection direction = TextDirection.ltr}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(GetMaterialApp(
      locale: const Locale('ka', 'GE'),
      home: Builder(builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: direction,
          child: Scaffold(body: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(20), child: child))),
        ),
      )),
    ));
    await tester.pump();
  }

  for (final width in [320.0, 360.0]) {
    for (final scale in [0.8, 1.0, 1.5]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        testWidgets('Other Setup components fit ${width.toInt()} / $scale / ${direction.name}', (tester) async {
          final tagController = TextEditingController();
          final snippetController = TextEditingController();
          addTearDown(tagController.dispose);
          addTearDown(snippetController.dispose);
          final store = StoreController(storeServiceInterface: _UnusedStoreService());
          await mount(tester, Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AddItemSectionHeaderWidget(
                title: ka['tag']!,
                subTitle: ka['item_tag_setup'],
                showAction: true,
                child: AddItemTagEditor(
                  controller: tagController,
                  tags: const ['გრძელი ქართული პროდუქტის საძიებო ტეგი', 'ალერგენების გარეშე'],
                  onAdd: (_) {},
                  onRemove: (_) {},
                ),
              ),
              const SizedBox(height: 20),
              AddItemSectionHeaderWidget(
                title: ka['additional_images']!,
                subTitle: ka['thumbnail_image_format']!.replaceAll('@size', '10'),
                child: AddItemImagesGrid(itemCount: 2, itemBuilder: (_, index) => index == 0
                  ? const ColoredBox(color: Colors.green)
                  : AddItemImageUploadTile(countText: '1/5', onTap: () {})),
              ),
              const SizedBox(height: 20),
              AddItemAdaptiveRow(
                leading: MetaSeoItem(title: ka['max_video_preview']!, value: true, callback: (_) {}),
                trailing: CustomTextFieldWidget(controller: snippetController, hintText: '1', showLabelText: false),
              ),
              const SizedBox(height: 20),
              LabelWidget(
                labelText: 'პროდუქტის გრძელი პარამეტრის დასახელება',
                padding: const EdgeInsets.all(10),
                child: Row(children: [Expanded(child: Text(ka['status']!)), Switch(value: true, onChanged: (_) {})]),
              ),
              const SizedBox(height: 20),
              CustomTimePickerWidget(title: '${ka['available_time_starts']} *', time: null, onTimeChanged: (_) {}),
              const SizedBox(height: 20),
              ProductVideoWidget(storeController: store),
            ],
          ), width: width, scale: scale, direction: direction);

          expect(tester.takeException(), isNull);
          final subtitleElement = tester.element(find.text(ka['item_tag_setup']!));
          expect(MediaQuery.textScalerOf(subtitleElement).scale(14), closeTo(14 * scale, 0.001));
          final label = tester.getRect(find.text('${ka['available_time_starts']} *'));
          final clock = tester.getRect(find.byIcon(Icons.access_time_filled));
          expect(label.bottom, lessThanOrEqualTo(clock.top));
          final tile = tester.getRect(find.byType(AddItemImageUploadTile));
          final count = tester.getRect(find.text('1/5'));
          expect(count.bottom, lessThanOrEqualTo(tile.bottom));
          expect(find.text('Other Setup'), findsNothing);
          expect(find.text('Generate'), findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }

  testWidgets('tag add still submits once and clears input; removal keeps the original index', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final added = <String>[];
    final removed = <int>[];
    await mount(tester, AddItemTagEditor(controller: controller, tags: const ['არსებული ტეგი'], onAdd: added.add, onRemove: removed.add));

    await tester.enterText(find.byType(TextFormField), ' ახალი ტეგი ');
    await tester.tap(find.text(ka['add']!));
    await tester.pump();
    expect(added, ['ახალი ტეგი']);
    expect(controller.text, isEmpty);
    await tester.tap(find.byTooltip(ka['delete']!));
    expect(removed, [0]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('translated/scaled dropdown opens and preserves selected value callback', (tester) async {
    String? selected;
    await mount(tester, CustomDropdownButton(
      hintText: ka['select_vat_tax'],
      dropdownMenuItems: [DropdownMenuItem(value: 'vat', child: Row(children: [Expanded(child: Text('გრძელი ქართული დასახელების გადასახადი (18%)', maxLines: 2, overflow: TextOverflow.ellipsis)), const Icon(Icons.check)]))],
      onChanged: (value) => selected = value,
    ));
    await tester.tap(find.byType(CustomDropdownButton));
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('გრძელი ქართული დასახელების გადასახადი (18%)').last);
    await tester.pump(const Duration(milliseconds: 350));
    expect(selected, 'vat');
    expect(tester.takeException(), isNull);
  });

  testWidgets('video mode labels wrap and still switch to the editable URL field', (tester) async {
    final store = StoreController(storeServiceInterface: _UnusedStoreService());
    await mount(tester, ProductVideoWidget(storeController: store));
    await tester.tap(find.text(ka['use_video_link']!));
    await tester.pump(const Duration(milliseconds: 350));
    expect(store.toggleVideo, isFalse);
    await tester.enterText(find.byType(TextFormField), 'https://example.com/video.mp4');
    expect(store.videoLink, 'https://example.com/video.mp4');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Other Setup headings/subtitles are Georgian and keep the configured upload limit', () {
    for (final key in ['other_setup', 'price_variation', 'item_tag_setup', 'additional_images', 'food_info_setup', 'price_other_info', 'price_setup', 'item_variation_setup', 'Generate', 'generating', 'product_video_optional_hint']) {
      expect(ka[key], contains(RegExp(r'[ა-ჰ]')), reason: key);
    }
    expect(ka['thumbnail_image_format'], contains('@size'));
  });
}
