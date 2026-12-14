import 'package:sixam_mart_store/features/store/domain/models/unit_model.dart';

class TechnicalUnitSelection {
  static int? resolve({
    required bool isEditing,
    required bool changedInForm,
    required int? chosenUnitId,
    required int? storedUnitId,
    required String? storedUnitName,
    required List<UnitModel> units,
  }) {
    if (changedInForm) return chosenUnitId;
    if (!isEditing) return null;
    if (storedUnitId != null && storedUnitId > 0) return storedUnitId;
    final name = storedUnitName?.trim().toLowerCase();
    if (name == null || name.isEmpty) return null;
    final matches = units.where((unit) => unit.unit?.trim().toLowerCase() == name);
    return matches.length == 1 ? matches.single.id : null;
  }
}
