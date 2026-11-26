import 'package:flutter_test/flutter_test.dart';
import 'package:maqyas_engine/maqyas_engine.dart';

void main() {
  group('Phase 10.3 & 10.4 — Dynamic Item Types, Cutting Rules & Accessory Rules', () {
    test('Custom item type calculates using its own cutting and accessory rules', () {
      final rules = [
        // Cutting rule specific to hinged_door + system_2000_beaded
        CalculationRule(
          id: 'door_frame_v',
          itemCode: 'door_frame_vertical',
          profileSystemId: SeedRules.system2000Beaded,
          itemTypeId: 'hinged_door',
          nameArabic: 'حلق باب عمودي',
          outputKind: 'profile',
          profileType: 'frame',
          lengthFormula: 'H - 2',
          quantityFormula: '2',
          effectiveAt: DateTime(2026, 1, 1),
        ),
        // Accessory rule specific to hinged_door across ALL profile systems (*)
        CalculationRule(
          id: 'door_hinges_rule',
          itemCode: 'door_hinges',
          profileSystemId: '*',
          itemTypeId: 'hinged_door',
          nameArabic: 'مفصلات باب ثقيل',
          outputKind: 'accessory',
          accessoryUnit: 'piece',
          lengthFormula: '0',
          quantityFormula: '3',
          effectiveAt: DateTime(2026, 1, 1),
        ),
        CalculationRule(
          id: 'door_lock_rule',
          itemCode: 'door_lock',
          profileSystemId: '*',
          itemTypeId: 'hinged_door',
          nameArabic: 'قفل ومسكّة باب',
          outputKind: 'accessory',
          accessoryUnit: 'piece',
          lengthFormula: '0',
          quantityFormula: '1',
          effectiveAt: DateTime(2026, 1, 1),
        ),
      ];

      final engine = CalculatorEngine(rules: rules);
      const spec = UnitSpecification(
        widthCm: 100,
        heightCm: 210,
        unitType: 'hinged_door',
        profileSystemId: SeedRules.system2000Beaded,
      );

      final result = engine.calculate(spec);

      expect(result.issues.any((i) => i.severity == IssueSeverity.error), isFalse);
      expect(result.pieces.length, 1);
      expect(result.pieces.first.itemCode, 'door_frame_vertical');
      expect(result.pieces.first.lengthCm, 208.0);
      expect(result.pieces.first.quantity, 2);

      expect(result.accessories.length, 2);
      final hinges = result.accessories.firstWhere((a) => a.code == 'door_hinges');
      expect(hinges.quantity, 3);
      expect(hinges.unit, 'piece');
      final lock = result.accessories.firstWhere((a) => a.code == 'door_lock');
      expect(lock.quantity, 1);
    });

    test('Custom item type with no rules returns a clear warning and empty results', () {
      final engine = CalculatorEngine(
        rules: [
          CalculationRule(
            id: 'win_only',
            itemCode: 'track',
            profileSystemId: SeedRules.system2000Beaded,
            itemTypeId: 'window',
            nameArabic: 'سكة شباك',
            outputKind: 'profile',
            lengthFormula: 'W',
            quantityFormula: '2',
            effectiveAt: DateTime(2026, 1, 1),
          ),
        ],
      );

      const spec = UnitSpecification(
        widthCm: 100,
        heightCm: 200,
        unitType: 'balcony_rail',
        profileSystemId: SeedRules.system2000Beaded,
      );

      final result = engine.calculate(spec);
      expect(result.pieces, isEmpty);
      expect(result.accessories, isEmpty);
      expect(result.issues, isNotEmpty);
      expect(result.issues.first.severity, IssueSeverity.warning);
    });

    test('Existing window calculation remains 100% backward compatible with seed rules', () {
      const engine = CalculatorEngine();
      const spec = UnitSpecification(
        widthCm: 120,
        heightCm: 150,
        unitType: 'window',
        profileSystemId: SeedRules.system2000Beaded,
      );

      final result = engine.calculate(spec);
      expect(result.issues.any((i) => i.severity == IssueSeverity.error), isFalse);
      expect(result.pieces, isNotEmpty);
      expect(result.accessories, isNotEmpty);
    });

    test('RuleValidator accepts accessory rules without a length formula', () {
      final accRule = CalculationRule(
        id: 'acc_1',
        itemCode: 'door_hinges',
        profileSystemId: '*',
        itemTypeId: 'hinged_door',
        nameArabic: 'مفصلات باب',
        outputKind: 'accessory',
        accessoryUnit: 'piece',
        lengthFormula: '0',
        quantityFormula: '3',
        effectiveAt: DateTime(2026, 1, 1),
      );

      final validation = RuleValidator.validate(accRule);
      expect(validation.isValid, isTrue, reason: validation.errorMessages.join(', '));
    });

    test('Conditional accessory rule does not block cuts when condition is false', () {
      final rules = [
        CalculationRule(
          id: 'door_frame_450',
          itemCode: 'F-01',
          profileSystemId: '450',
          itemTypeId: 'hinged_door',
          nameArabic: 'حلق باب',
          outputKind: 'profile',
          lengthFormula: 'H - 2',
          quantityFormula: '2',
          effectiveAt: DateTime(2026, 1, 1),
        ),
        CalculationRule(
          id: 'door_extra_hinge_450',
          itemCode: 'F-02',
          profileSystemId: '450',
          itemTypeId: 'hinged_door',
          nameArabic: 'مفصلة إضافية',
          outputKind: 'accessory',
          accessoryUnit: 'piece',
          lengthFormula: '0',
          quantityFormula: '1',
          conditions: const ['H == 100'],
          effectiveAt: DateTime(2026, 1, 1),
        ),
      ];

      final engine = CalculatorEngine(rules: rules);

      // When H = 200 (condition false): cuts still calculate, accessory skipped cleanly
      final res200 = engine.calculate(const UnitSpecification(
        widthCm: 90,
        heightCm: 200,
        unitType: 'hinged_door',
        profileSystemId: '450',
      ));
      expect(res200.issues.any((i) => i.severity == IssueSeverity.error), isFalse);
      expect(res200.pieces.length, 1);
      expect(res200.pieces.first.lengthCm, 198.0);
      expect(res200.accessories, isEmpty);

      // When H = 100 (condition true): both cuts and accessory appear
      final res100 = engine.calculate(const UnitSpecification(
        widthCm: 90,
        heightCm: 100,
        unitType: 'hinged_door',
        profileSystemId: '450',
      ));
      expect(res100.pieces.length, 1);
      expect(res100.accessories.length, 1);
      expect(res100.accessories.first.code, 'F-02');
    });
  });
}
