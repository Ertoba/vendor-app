import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/store/domain/models/unit_model.dart';
import 'package:sixam_mart_store/features/store/domain/services/technical_unit_selection.dart';

void main() {
  final units = [UnitModel(id: 1, unit: 'Litre'), UnitModel(id: 2, unit: 'Piece')];
  int? resolve({bool edit = false, bool changed = false, int? choice, int? stored, String? name}) =>
      TechnicalUnitSelection.resolve(isEditing: edit, changedInForm: changed,
        chosenUnitId: choice, storedUnitId: stored, storedUnitName: name, units: units);

  test('a fresh Nintendo Switch never inherits the first unit or stale state', () {
    expect(resolve(), isNull);
    expect(resolve(choice: 1, stored: 1, name: 'Litre'), isNull);
  });
  test('explicit selection or clearing acts only on this form', () {
    expect(resolve(changed: true, choice: 2), 2);
    expect(resolve(edit: true, changed: true, stored: 1), isNull);
  });
  test('editing retains saved choice by id and legacy rows use an exact match', () {
    expect(resolve(edit: true, stored: 2, name: 'ცალი'), 2);
    expect(resolve(edit: true, name: ' piece '), 2);
    expect(resolve(edit: true, name: 'Unknown'), isNull);
  });
}
