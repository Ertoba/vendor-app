import 'dart:math' as math;

import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_text_field_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Keep associated labels and controls together when translated/scaled text
/// cannot share a compact phone row. The inherited text scaler is untouched.
class AddItemAdaptiveRow extends StatelessWidget {
  final Widget leading;
  final Widget trailing;

  const AddItemAdaptiveRow({super.key, required this.leading, required this.trailing});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 480) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [leading, const SizedBox(height: Dimensions.paddingSizeSmall), trailing],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: leading),
          const SizedBox(width: Dimensions.paddingSizeDefault),
          Expanded(flex: 2, child: trailing),
        ],
      );
    },
  );
}

class AddItemTagEditor extends StatelessWidget {
  final TextEditingController controller;
  final List<String?> tags;
  final ValueChanged<String> onAdd;
  final ValueChanged<int> onRemove;

  const AddItemTagEditor({super.key, required this.controller, required this.tags, required this.onAdd, required this.onRemove});

  void _add(String? value) {
    if (value != null && value.trim().isNotEmpty) {
      onAdd(value.trim());
      controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AddItemAdaptiveRow(
        leading: CustomTextFieldWidget(
          hintText: 'tag'.tr,
          labelText: 'tag'.tr,
          controller: controller,
          inputAction: TextInputAction.done,
          onSubmit: _add,
        ),
        trailing: CustomButtonWidget(buttonText: 'add'.tr, onPressed: () => _add(controller.text)),
      ),
      if (tags.isNotEmpty) ...[
        const SizedBox(height: Dimensions.paddingSizeDefault),
        LayoutBuilder(builder: (context, constraints) => Wrap(
          spacing: Dimensions.paddingSizeExtraSmall,
          runSpacing: Dimensions.paddingSizeExtraSmall,
          children: List.generate(tags.length, (index) => ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth),
            child: InputChip(
              label: Text(tags[index] ?? '', style: robotoRegular),
              onDeleted: () => onRemove(index),
              deleteButtonTooltipMessage: 'delete'.tr,
            ),
          )),
        )),
      ],
    ],
  );
}

class AddItemImagesGrid extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  const AddItemImagesGrid({super.key, required this.itemCount, required this.itemBuilder});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final columns = constraints.maxWidth < 240 ? 1 : constraints.maxWidth < 520 ? 2 : 3;
    final cellWidth = (constraints.maxWidth - Dimensions.paddingSizeSmall * (columns - 1)) / columns;
    final contentHeight = 130 + MediaQuery.textScalerOf(context).scale(Dimensions.fontSizeSmall) * 3.8;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: Dimensions.paddingSizeSmall,
        mainAxisSpacing: Dimensions.paddingSizeSmall,
        mainAxisExtent: math.max(cellWidth, contentHeight),
      ),
      itemBuilder: itemBuilder,
    );
  });
}

class AddItemImageUploadTile extends StatelessWidget {
  final String countText;
  final VoidCallback onTap;

  const AddItemImageUploadTile({super.key, required this.countText, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
    child: DottedBorder(
      options: RoundedRectDottedBorderOptions(
        radius: const Radius.circular(Dimensions.radiusDefault),
        dashPattern: const [8, 4],
        color: Theme.of(context).primaryColor.withValues(alpha: 0.5),
      ),
      child: Container(
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_a_photo, size: 28, color: Theme.of(context).disabledColor),
            const SizedBox(height: Dimensions.paddingSizeSmall),
            Text('click_to_upload'.tr, textAlign: TextAlign.center, style: robotoBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            Text(countText, textAlign: TextAlign.center, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
          ],
        ),
      ),
    ),
  );
}
