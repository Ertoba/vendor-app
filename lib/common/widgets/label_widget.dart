import 'package:flutter/material.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class LabelWidget extends StatelessWidget {
  final String labelText;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const LabelWidget({super.key, required this.labelText, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [

      Text(labelText, style: robotoRegular.copyWith(color: Theme.of(context).disabledColor, fontSize: Dimensions.fontSizeSmall)),
      const SizedBox(height: Dimensions.paddingSizeExtraSmall),

      Container(
        padding: padding,
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.2)),
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        ),
        child: child,
      ),

    ]);
  }
}
