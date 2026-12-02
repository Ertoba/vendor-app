import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer_animation/shimmer_animation.dart';
import 'package:sixam_mart_store/common/widgets/custom_ink_well_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class AddItemSectionHeaderWidget extends StatelessWidget {
  final String title;
  final String? subTitle;
  final bool isRequired;
  final String? requiredText;
  final String actionText;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool showAction;
  final IconData actionIcon;
  final Color actionColor;
  final Widget child;

  const AddItemSectionHeaderWidget({super.key, required this.title, this.subTitle, this.isRequired = false, this.requiredText, this.actionText = 'Generate', this.onTap, this.isLoading = false, this.showAction = false, this.actionIcon = Icons.auto_awesome, this.actionColor = Colors.blue, required this.child});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _AdaptiveSectionHeading(
        title: Text.rich(
          TextSpan(text: title, children: isRequired ? [TextSpan(text: ' ${requiredText ?? '*'}', style: robotoSemiBold.copyWith(color: Theme.of(context).colorScheme.error, fontSize: Dimensions.fontSizeSmall))] : null),
          style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeDefault),
        ),
        action: showAction ? _SectionAction(text: actionText, onTap: onTap, isLoading: isLoading, icon: actionIcon, color: actionColor) : null,
      ),
      if (subTitle != null) ...[
        const SizedBox(height: Dimensions.paddingSizeExtraSmall),
        Text(subTitle!, style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault, color: Theme.of(context).disabledColor.withValues(alpha: 0.95))),
      ],
      const SizedBox(height: Dimensions.paddingSizeExtraLarge),
      child,
    ],
  );
}

class AiGenerateWrapper extends StatelessWidget {
  final String? title;
  final String actionText;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool showAction;
  final IconData actionIcon;
  final Color actionColor;
  final Widget child;

  const AiGenerateWrapper({super.key, this.title, this.actionText = 'Generate', this.onTap, this.isLoading = false, this.showAction = true, this.actionIcon = Icons.auto_awesome, this.actionColor = Colors.blue, required this.child});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title != null || showAction) ...[
        _AdaptiveSectionHeading(
          title: Text(title ?? '', style: robotoSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge)),
          action: showAction ? _SectionAction(text: actionText, onTap: onTap, isLoading: isLoading, icon: actionIcon, color: actionColor) : null,
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),
      ],
      child,
    ],
  );
}

class _AdaptiveSectionHeading extends StatelessWidget {
  final Widget title;
  final Widget? action;

  const _AdaptiveSectionHeading({required this.title, this.action});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    if (action == null) return title;
    if (constraints.maxWidth < 480) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [title, const SizedBox(height: Dimensions.paddingSizeExtraSmall), Align(alignment: AlignmentDirectional.centerEnd, child: action)],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Expanded(child: title), const SizedBox(width: Dimensions.paddingSizeSmall), Flexible(child: action!)],
    );
  });
}

class _SectionAction extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool isLoading;
  final IconData icon;
  final Color color;

  const _SectionAction({required this.text, required this.onTap, required this.isLoading, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => CustomInkWellWidget(
    radius: Dimensions.radiusDefault,
    onTap: onTap ?? () {},
    highlightColor: Colors.transparent,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
      child: Shimmer(
        enabled: isLoading,
        color: color,
        duration: const Duration(seconds: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: Dimensions.fontSizeSmall, color: color),
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            Flexible(child: Text(isLoading ? 'generating'.tr : text.tr, style: robotoMedium.copyWith(fontSize: Dimensions.fontSizeSmall, color: color))),
          ],
        ),
      ),
    ),
  );
}
