import '../ast/evaluator.dart';
import '../models/calculation_result.dart';
import '../models/calculation_rule.dart';
import '../models/unit_specification.dart';

class RuleSelectionResult {
  final CalculationRule? selectedRule;
  final RuleIssue? issue;

  const RuleSelectionResult({this.selectedRule, this.issue});

  bool get hasRule => selectedRule != null;
  bool get hasIssue => issue != null;
}

class RuleSelector {
  final List<CalculationRule> allRules;

  const RuleSelector(this.allRules);

  /// Returns all distinct item codes with approved rules for the given profile system and item type
  List<String> getAvailableItemCodes({
    required String profileSystemId,
    String itemTypeId = '*',
  }) {
    final seen = <String>{};
    final items = <String>[];
    for (final r in allRules) {
      final matchesSystem = r.matchesProfileSystem(profileSystemId);
      final matchesType =
          itemTypeId == '*' || r.matchesItemType(itemTypeId);
      if (matchesSystem && matchesType && r.isApproved) {
        if (seen.add(r.itemCode)) {
          items.add(r.itemCode);
        }
      }
    }
    return items;
  }

  /// Selects the authoritative rule for a specific itemCode given unit specifications
  RuleSelectionResult selectRule({
    required String itemCode,
    required UnitSpecification spec,
    DateTime? atTime,
  }) {
    final now = atTime ?? DateTime.now();
    final env = spec.toEnvironment();

    // 1. Filter by profile system, item type & itemCode
    final candidateRules = allRules.where((r) {
      return r.matchesProfileSystem(spec.profileSystemId) &&
          r.matchesItemType(spec.unitType) &&
          r.itemCode == itemCode;
    }).toList();

    if (candidateRules.isEmpty) {
      return RuleSelectionResult(
        issue: RuleIssue(
          itemCode: itemCode,
          message: 'No rule defined for item "$itemCode" in system "${spec.profileSystemId}".',
          severity: IssueSeverity.error,
        ),
      );
    }

    // 2. Filter status approved and effectiveAt <= now
    final approvedRules = candidateRules.where((r) {
      return r.status == RuleStatus.approved && r.effectiveAt.isBefore(now.add(const Duration(minutes: 1)));
    }).toList();

    if (approvedRules.isEmpty) {
      return RuleSelectionResult(
        issue: RuleIssue(
          itemCode: itemCode,
          message: 'No approved and active rule available for "$itemCode" (only drafts or archived).',
          severity: IssueSeverity.error,
        ),
      );
    }

    // 3. Filter by unit necessity (e.g. screen rules only if hasScreen is true)
    if (itemCode.startsWith('screen_') && (!spec.hasScreen || spec.screenCount <= 0)) {
      // Item not needed for this unit, return empty without error
      return const RuleSelectionResult();
    }

    // 4. Evaluate conditions for each candidate rule
    final matchingRules = <CalculationRule>[];
    for (final rule in approvedRules) {
      var allConditionsPass = true;
      for (final cond in rule.conditions) {
        try {
          final isTrue = ExpressionEvaluator.evaluateCondition(cond, env);
          if (!isTrue) {
            allConditionsPass = false;
            break;
          }
        } catch (e) {
          allConditionsPass = false;
          break;
        }
      }
      if (allConditionsPass) {
        matchingRules.add(rule);
      }
    }

    if (matchingRules.isEmpty) {
      // Conditional accessory rules are optional: if their condition does not match
      // this unit's dimensions/options, simply skip the accessory without blocking cuts.
      if (approvedRules.every((r) => r.isAccessoryRule)) {
        return const RuleSelectionResult();
      }
      return RuleSelectionResult(
        issue: RuleIssue(
          itemCode: itemCode,
          message: 'No matching rule conditions satisfied for "$itemCode" (Dimensions: ${spec.widthCm}x${spec.heightCm}, System: ${spec.profileSystemId}). Rule missing - never guess.',
          severity: IssueSeverity.error,
        ),
      );
    }

    // 5. Sort by specificity (exact itemType > '*', exact profileSystem > '*'),
    // then priority, then latest version
    int specificityScore(CalculationRule r) {
      var score = 0;
      if (r.itemTypeId != '*' && r.itemTypeId.isNotEmpty) score += 2;
      if (r.profileSystemId != '*' && r.profileSystemId.isNotEmpty) score += 1;
      return score;
    }

    matchingRules.sort((a, b) {
      final specDiff = specificityScore(b).compareTo(specificityScore(a));
      if (specDiff != 0) return specDiff;
      if (b.priority != a.priority) {
        return b.priority.compareTo(a.priority); // highest priority first
      }
      return b.version.compareTo(a.version); // latest version first
    });

    final topRule = matchingRules.first;
    final topSpecificity = specificityScore(topRule);

    // Check for equal-specificity, equal-priority, equal-version conflict
    final conflicts = matchingRules
        .where(
          (r) =>
              specificityScore(r) == topSpecificity &&
              r.priority == topRule.priority &&
              r.version == topRule.version &&
              r.id != topRule.id,
        )
        .toList();
    if (conflicts.isNotEmpty) {
      return RuleSelectionResult(
        issue: RuleIssue(
          itemCode: itemCode,
          message: 'Conflict: Multiple approved rules have equal priority (${topRule.priority}) and version (${topRule.version}) for item "$itemCode".',
          severity: IssueSeverity.error,
        ),
      );
    }

    return RuleSelectionResult(selectedRule: topRule);
  }
}
