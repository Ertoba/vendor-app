import 'package:card_swiper/card_swiper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_bottom_sheet_widget.dart';
import 'package:sixam_mart_store/common/widgets/custom_button_widget.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/business/domain/models/package_model.dart';
import 'package:sixam_mart_store/features/business/widgets/package_card_widget.dart';
import 'package:sixam_mart_store/features/splash/controllers/splash_controller.dart';
import 'package:sixam_mart_store/features/subscription/controllers/subscription_controller.dart';
import 'package:sixam_mart_store/features/subscription/widgets/renew_subscription_plan_bottom_sheet.dart';
import 'package:sixam_mart_store/features/subscription/widgets/subscription_dialog_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

class ChangeSubscriptionPlanBottomSheet extends StatefulWidget {
  final bool businessIsCommission;
  const ChangeSubscriptionPlanBottomSheet({super.key, required this.businessIsCommission});

  @override
  State<ChangeSubscriptionPlanBottomSheet> createState() => _ChangeSubscriptionPlanBottomSheetState();
}

class _ChangeSubscriptionPlanBottomSheetState extends State<ChangeSubscriptionPlanBottomSheet> {

  final SwiperController swiperController = SwiperController();

  @override
  void initState() {
    super.initState();
    Get.find<SubscriptionController>().preparePlanPicker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fetchPackages();
    });
  }

  Future<void> _fetchPackages() => Get.find<SubscriptionController>().getPackageList();

  @override
  void dispose() {
    swiperController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SubscriptionController>(builder: (subscriptionController) {

      final profile = subscriptionController.profileModel;
      final stores = profile?.stores;
      final store = stores == null || stores.isEmpty ? null : stores.first;
      final businessIsUnsubscribed = store?.storeBusinessModel == 'unsubscribed';
      final businessIsNone = store?.storeBusinessModel == 'none';
      final isRentalModule = Get.find<AuthController>().getModuleType() == 'rental';
      final packages = subscriptionController.packageList;
      final activeId = widget.businessIsCommission ? -1 : profile?.subscription?.package?.id;
      final int activePackageIndex = activeId == null
          ? -1 : packages?.indexWhere((plan) => plan.id == activeId) ?? -1;

      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(Dimensions.radiusExtraLarge),
            topRight: Radius.circular(Dimensions.radiusExtraLarge),
          ),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [

          Container(
            margin: const EdgeInsets.only(top: Dimensions.paddingSizeLarge, bottom: Dimensions.paddingSizeDefault),
            height: 5, width: 50,
            decoration: BoxDecoration(
              color: Theme.of(context).disabledColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            ),
          ),

          Text(
            (businessIsNone || (businessIsUnsubscribed && (subscriptionController.profileModel?.subscription == null))) ? 'chose_a_business'.tr : 'change_subscription_plan'.tr,
            style: robotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          Text(
            (businessIsNone || (businessIsUnsubscribed && (subscriptionController.profileModel?.subscription == null))) ? 'chose_a_business_plan_to_get_better_experience'.tr : 'renew_or_shift_your_plan_to_get_better_experience'.tr,
            style: robotoRegular.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).textTheme.bodyLarge!.color?.withValues(alpha: 0.5)),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

           Flexible(child: SizedBox(
             height: packages == null || packages.isEmpty ? 155 : 470,
             child: packages == null
               ? Center(child: subscriptionController.packageLoadFailed
                   ? Column(mainAxisSize: MainAxisSize.min, children: [
                       Text('something_went_wrong'.tr),
                       TextButton(onPressed: _fetchPackages, child: Text('try_again'.tr)),
                     ])
                   : const CircularProgressIndicator())
               : packages.isNotEmpty ? Swiper(
               itemCount: packages.length,
               index: activePackageIndex >= 0 ? activePackageIndex : 0,
               viewportFraction: 0.60,
               controller: swiperController,
               onIndexChanged: (index) {
                 if (subscriptionController.activeSubscriptionIndex != index) {
                   subscriptionController.selectSubscriptionCard(index);
                   subscriptionController.activePackage(activePackageIndex == index);
                 }
               },
               itemBuilder: (context, index) {

                 Packages package = packages[index];
                 bool isCommission = package.id == -1;

                 return Stack(children: [

                   PackageCardWidget(
                     currentIndex: subscriptionController.activeSubscriptionIndex == index ? index : null,
                     package: package, fromChangePlan: true, isRental: isRentalModule,
                   ),

                   Positioned(
                     bottom: 0, left: 0, right: 0,
                     child: Padding(
                       padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtremeLarge, vertical: Dimensions.paddingSizeLarge),
                       child: !subscriptionController.isLoading ? CustomButtonWidget(
                         color: subscriptionController.activeSubscriptionIndex == index ? Colors.deepOrangeAccent.withValues(alpha: 0.9) : Colors.cyan.shade700,
                         buttonText: (subscriptionController.isActivePackage != null && subscriptionController.isActivePackage == true && activePackageIndex != -1 && (!isCommission && !widget.businessIsCommission))
                             ? 'renew'.tr : (isCommission && widget.businessIsCommission) ? 'current_plan'.tr : (businessIsNone || (businessIsUnsubscribed && (subscriptionController.profileModel?.subscription == null))) ? 'purchase'.tr : 'shift_this_plan'.tr,
                         radius: Dimensions.radiusDefault,
                         onPressed: (isCommission && widget.businessIsCommission) || store?.id == null ? null : () {
                           subscriptionController.selectSubscriptionCard(index);
                           subscriptionController.activePackage(activePackageIndex == index);

                           if(((subscriptionController.isActivePackage == true && activePackageIndex != -1) && (businessIsUnsubscribed || businessIsNone))
                               || (businessIsUnsubscribed && (subscriptionController.profileModel!.subscription == null)
                                   && (Get.find<SplashController>().configModel!.subscriptionBusinessModel != 0) && packages.any((plan) => plan.id != -1)) || businessIsNone) {
                             showCustomBottomSheet(
                               child: RenewSubscriptionPlanBottomSheet(
                                 isRenew: true,
                                 package: package,
                                 checkProductLimitModel: null,
                                 nonSubscription: businessIsNone || (businessIsUnsubscribed && (subscriptionController.profileModel?.subscription == null)),
                               ),
                             );
                           }else if((isCommission && (businessIsUnsubscribed || businessIsNone)) || isCommission) {
                             Get.dialog(SubscriptionDialogWidget(
                               icon: Images.support,
                               title: 'are_you_sure'.tr,
                               description: 'you_want_to_migrate_to_commission'.tr,
                               onYesPressed: () {
                                 subscriptionController.renewBusinessPlan(storeId: store!.id.toString(), isCommission: true);
                               },
                             ), useSafeArea: false);
                           } else {
                             subscriptionController.getProductLimit(
                               storeId: store!.id!,
                               packageId: package.id!,
                               activePackage: activePackageIndex >= 0 ? packages[activePackageIndex] : null,
                               package: package,
                             );
                           }
                         },
                       ) : const Center(child: SizedBox(height: 35, width: 35, child: CircularProgressIndicator(color: Colors.white))),
                     ),
                   ),

                 ]);
               },
              ) : Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('no_package_available'.tr)])),
           )),

          const SizedBox(height: 40),

        ]),
      );
    });
  }
}
