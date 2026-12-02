import 'dart:async';
import 'package:sixam_mart_store/features/addon/models/addon_category_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/store/domain/models/item_model.dart';
import 'package:sixam_mart_store/common/widgets/custom_snackbar_widget.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/addon/domain/services/addon_service_interface.dart';

class AddonController extends GetxController implements GetxService {
  final AddonServiceInterface addonServiceInterface;
  AddonController({required this.addonServiceInterface});

  List<AddOns>? _addonList;
  List<AddOns>? get addonList => _addonList;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _addonLoadFailed = false;
  bool get addonLoadFailed => _addonLoadFailed;

  List<AddonCategoryModel>? _addonCategoryList;
  List<AddonCategoryModel>? get addonCategoryList => _addonCategoryList;

  String? _addonCategoryName;
  String? get addonCategoryName => _addonCategoryName;

  int? _addonCategoryId;
  int? get addonCategoryId => _addonCategoryId;

  Future<List<int?>> getAddonList() async {
    _addonLoadFailed = false;
    update();
    try {
      final List<AddOns>? addonList = await addonServiceInterface.getAddonList();
      _addonLoadFailed = addonList == null;
      if(addonList != null) {
        _addonList = addonList;
        return addonServiceInterface.prepareAddonIds(addonList);
      }
    } catch (_) {
      _addonLoadFailed = true;
    } finally {
      update();
    }
    return <int?>[];
  }

  Future<void> addAddon(AddOns addonModel) async {
    await _saveAddon(() => addonServiceInterface.addAddon(addonModel), 'addon_added_successfully');
  }

  Future<void> updateAddon(AddOns addonModel) async {
    await _saveAddon(() => addonServiceInterface.updateAddon(addonModel), 'addon_updated_successfully');
  }

  Future<void> deleteAddon(int? addonID) async {
    await _saveAddon(() => addonServiceInterface.deleteAddon(addonID), 'addon_removed_successfully');
  }

  Future<void> _saveAddon(Future<bool> Function() request, String successKey) async {
    if (_isLoading) return;
    _isLoading = true;
    update();
    try {
      final bool isSuccess = await request();
      if(isSuccess) {
        onAddonSaved(successKey.tr);
        unawaited(getAddonList());
      }
    } catch (_) {
      onAddonError();
    } finally {
      _isLoading = false;
      update();
    }
  }

  void onAddonSaved(String message) {
    Get.back();
    showCustomSnackBar(message, isError: false);
  }

  void onAddonError() {
    showCustomSnackBar('request_failed'.tr);
  }

  Future<void> getAddonCategoryList() async {
    List<AddonCategoryModel>? addonCategoryList = await addonServiceInterface.getAddonCategory(moduleId: Get.find<ProfileController>().profileModel!.stores![0].module!.id!);
    if(addonCategoryList != null) {
      _addonCategoryList = [];
      _addonCategoryList!.addAll(addonCategoryList);
    }
    update();
  }

  void setAddonCategoryName(String? name) {
    _addonCategoryName = name;
    update();
  }

  void setAddonCategoryId(int? id) {
    _addonCategoryId = id;
    update();
  }

  void setAddonCategory(int? id){
    _addonCategoryId = id;
    _addonCategoryName = _addonCategoryList?.firstWhere((category) => category.id == id, orElse: () => AddonCategoryModel(id: id, name: '')).name;
  }

  void resetAddonCategory() {
    _addonCategoryName = null;
    _addonCategoryId = null;
  }

}
