# Phase 10 · Phase 5: Dynamic Fields per Item Type (Standalone Plan)

## 1. Goal

Allow the **Admin** to define and manage **dynamic input fields** per Item Type (`itemTypes/{id}.customFields`) and control which built-in fields are shown (`visibleFields`) — so that:
- The **Owner** only sees relevant properties for each item type (e.g., no `منخل` on a hinged door; sees `هل يوجد حشوة سفلية؟` and `عدد المفصلات` on a door, or `عدد الفواصل العمودية` on a facade).
- Every custom field value flows automatically into `UnitSpecification.customOptions` → `toEnvironment()` so **Cutting, Glass, and Accessory Rules** can use those fields in formulas and conditions **with zero Dart code changes**.

---

## 2. Data Model Changes

### 2.1 `CustomFieldDefinition` on `ItemTypeModel` (`itemTypes/{itemTypeId}`)

```jsonc
// itemTypes/hinged_door
{
  "code": "hinged_door",
  "nameArabic": "باب مفصلي",
  "visibleFields": ["glazingMode"],
  "customFields": [
    {
      "key": "hasKickPlate",
      "labelAr": "هل يوجد حشوة سفلية؟",
      "type": "bool",          // "bool" | "int" | "double" | "select"
      "defaultValue": false,
      "options": []            // used when type == "select", e.g. [{ "value": "left", "labelAr": "يسار" }]
    },
    {
      "key": "hingeCount",
      "labelAr": "عدد المفصلات",
      "type": "int",
      "defaultValue": 3,
      "min": 2,
      "max": 6
    }
  ]
}
```

### 2.2 Storage on `ProjectUnit` & `ProjectDefaults`

- `ProjectUnit.customOptions` (`Map<String, dynamic>`, default `{}`) stores per-item custom field values (e.g. `{"hasKickPlate": true, "hingeCount": 4}`).
- `ProjectUnit.toEngineSpec()` merges `...customOptions` into `UnitSpecification.customOptions` (which `UnitSpecification.toEnvironment()` **already** spreads into the formula evaluator!).
- Optional project-level defaults for custom fields can live in `ProjectDefaults.customOptions` with per-item override + 1-tap reset, following the exact same hierarchy as built-in defaults.

---

## 3. Implementation Breakdown

### Step 1 — Engine & Validation (`packages/maqyas_engine`)
- Extend `RuleValidator.validate(rule, {systemRules, extraAllowedVariables})` to accept `Set<String> extraAllowedVariables` (the selected item type's `customFields` keys).
- Validate custom field keys strictly with `^[a-zA-Z][a-zA-Z0-9_]*$` and disallow collisions with reserved variables (`W`, `H`, `N`, `sashCount`, `hasScreen`, etc.).

### Step 2 — ItemType & ProjectUnit Models (`lib/features/item_types/`, `lib/features/projects/`)
- Add `CustomFieldDefinition` model + `customFields` list to `ItemTypeModel` (`toMap` / `fromMap` / `copyWith`, backward-compatible default `const []`).
- Add `customOptions` map to `ProjectUnit` (`toFirestore` / `fromFirestore` / `copyWith`) and pass it into `UnitSpecification.customOptions` inside `toEngineSpec()`.
- Update `firestore.rules` (via `firestore-rules-author` subagent) if `customFields` schema validation is added to `isValidItemType`.

### Step 3 — Admin UI (`admin_item_types_screen.dart` & `admin_rules_screen.dart`)
- Inside `_ItemTypeEditorDialog`: add a **«الحقول المخصصة (Custom Fields)»** section where Admin can add / edit / remove custom fields (`key`, `labelAr`, `type`: `bool` / `int` / `double` / `select`, `defaultValue`, and options for `select`).
- Inside `AdminRulesScreen`:
  - Pass the selected item type's `customFields` keys to `RuleValidator.validate(..., extraAllowedVariables: ...)`.
  - Automatically show the selected item type's `customFields` as **1-tap quick-insert chips** below the `الشروط` and formula fields!

### Step 4 — Owner UI (`project_detail_screen.dart`, `quick_entry_sheet.dart`, `unit_editor_screen.dart`)
- Respect `itemType.visibleFields` when rendering built-in fields (e.g., hide `درفة منخل` when `'hasScreen'` is not in `visibleFields`).
- Render a clean `DynamicCustomFieldsSection` widget for `itemType.customFields`:
  - `bool` → `SwitchListTile` or dropdown (`نعم / لا`)
  - `int` / `double` → compact numeric `TextField` with optional min/max validation
  - `select` → `DropdownButtonFormField` with Arabic labels
- Changing any custom field saves immediately to `unit.customOptions` and recalculates Cut Plan & Requirements live.

---

## 4. Verification Plan

### Automated Tests (`test/features/phase10_dynamic_fields_test.dart`)
1. `ItemTypeModel` serializes/deserializes `customFields` (`bool`, `int`, `double`, `select`) with safe fallback for legacy docs without `customFields`.
2. `RuleValidator` accepts custom field keys when passed via `extraAllowedVariables` and rejects unknown variables.
3. `CalculatorEngine` evaluates cutting & accessory rules using `customOptions`:
   - `hasKickPlate == true` adds kick-plate cut piece; `false` skips it cleanly.
   - `quantityFormula: 'hingeCount'` outputs `3` by default and `4` when overridden on the unit.
   - `mullionCount` on a facade cuts `N` vertical mullions of `H - 4`.
4. Full `flutter analyze` (0 issues) and `flutter test` (all tests green).

### Manual QA
1. Admin adds `hasKickPlate` (bool) and `hingeCount` (int, default `3`) to `باب مفصلي`, and hides `hasScreen`.
2. Admin adds a cutting rule (`حشوة سفلية`, condition `hasKickPlate == true`) and accessory rule (`مفصلات باب`, qty `hingeCount`).
3. Owner creates `باب مفصلي 1` → confirms `منخل` is hidden, toggles `هل يوجد حشوة سفلية؟ = نعم`, changes `عدد المفصلات = 4` → verifies Cut Plan includes `حشوة سفلية` and Requirements includes `4 قطعة مفصلات باب`.
