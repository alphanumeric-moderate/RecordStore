# RecordStore vNext function inventory

## Snapshot and method

- Repository: `alphanumeric-moderate/RecordStore`
- Inventory branch: `redesign/two-module-core-and-messaging-2026-12-25`
- Source baseline: `main` / `f9d7295095c4ea63d695524c8526fb798ba54f50`
- Current PR head when the inventory started: `bffed934ec250fef23e08a5b85cb88ce56262923`
- Scope: every `.luau` file below `src/` on that immutable source snapshot (30 files).

The tables enumerate named function declarations and named function-valued assignments by source line. Anonymous callbacks are not individually named in this first pass; their count is included per file as the difference between keyword tokens and named declarations and they must be reviewed at their owning call sites during the body audit. The extractor is a line-anchored source scan, not a Luau AST, so multiline function-valued assignments and unusual declaration formatting require a second parser/review pass before this inventory can be called complete.

**Disposition values** are preliminary: `retain`, `rewrite`, `simplify`, `compatibility wrapper`, or `delete`. A disposition is not permission to remove a persisted format or break an external API. Before deleting an item, check repository callers, documented integrations, tests, and persisted data. Core persistence operation IDs and write reconciliation are retained even when generic business transactions are removed. Keep decoding/preserving legacy bytes where required for forward/backward compatibility.

## Architectural classification

| Area | Intended decision | Review workstream |
|---|---|---|
| Session ownership, fencing, read/write, snapshots, serialization, validation, revision reconciliation | Rewrite or retain based on invariant coverage | Tasks 4–6 |
| Governor, dispatcher, scheduler selection and lifecycle | Rewrite; preserve critical lease/save/release capacity | Task 7 |
| Existing profile-owner MessagingService takeover channel | Rewrite as bounded advisory transport; never ownership authority | Task 8 |
| Durable legacy per-profile queue and embedded Mailbox V2 | Delete from the new package; retain an explicit non-destructive retirement/compatibility decision for old keys | Task 9 |
| Generic record transactions, inbox receipts and outbox delivery APIs | Delete as user-facing business workflow APIs; preserve core write reconciliation and any necessary old-envelope read support | Task 9 |
| Durable Streams | Retain provisionally; this is distinct from the mailbox/outbox features the user asked to remove | Public API decision / Task 2 |
| PlayerDataCore, ValueBase binding, CodeNum adapters, purchases, erasure and maintenance integrations | Move outside the two-ModuleScript core package; preserve as app-level examples/adapters only where there is a documented consumer | Tasks 2–3, 9–10 |
| Duplicate V2 services and optional operational tooling | Externalize or remove after caller inventory; do not keep a third runtime ModuleScript | Tasks 2, 9–10 |

## Source counts (first-pass scan)


### `src/CodeNum/init.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 87 | `isFinite` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 92 | `isInteger` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 97 | `isWide` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 102 | `isRegister` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 107 | `isPrecise` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 119 | `registerState` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 128 | `preciseState` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 147 | `newBuffer` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 152 | `readLimb` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 157 | `writeLimb` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 162 | `trimLength` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 170 | `writeSmallMagnitude` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 189 | `smallMagnitudeLength` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 200 | `magnitudeLimb` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 217 | `addMagnitudeParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 258 | `subtractMagnitudeParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 293 | `multiplyMagnitudeSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 317 | `addMagnitudeSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 343 | `compareMagnitude` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 360 | `divideMagnitudeSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 373 | `bigFromDecimal` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 419 | `bigToString` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 452 | `bigToSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 467 | `compareMagnitudeToSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 491 | `exponentMagnitudeCompare` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 515 | `exponentCompare` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 551 | `exponentAdd` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 646 | `exponentAddSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 659 | `magnitudeDifferenceSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 699 | `magnitudeSumSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 734 | `exponentAlignment` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 778 | `checkExponent` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 798 | `exponentToString` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 811 | `exponentToNumber` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 824 | `shortestNumberString` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 834 | `formatWideMantissa` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 854 | `makeWide` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 881 | `tryNative` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 897 | `normalizeMantissa` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 929 | `registerScratch` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 938 | `writeRegisterNative` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 950 | `writeRegisterWide` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 981 | `writeRegisterPrecise` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 993 | `makeValue` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1060 | `numberToParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1087 | `getWideParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1101 | `getParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1114 | `negateExponent` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1121 | `registerValue` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1139 | `getNative` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1153 | `operandSign` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1170 | `validatePrecision` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1176 | `trimDecimalDigits` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1184 | `decimalComparePadded` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1196 | `decimalAddMagnitude` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1219 | `decimalAddSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1241 | `decimalSubtractMagnitude` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1268 | `roundDecimalDigits` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1301 | `acquireDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1319 | `releaseDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1329 | `copyDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1337 | `decimalStringToLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1352 | `trimDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1361 | `decimalLimbsToString` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1372 | `compareDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1387 | `addDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1408 | `subtractDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1429 | `multiplyDecimalLimbsSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1454 | `divideDecimalLimbsSmallInPlace` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1480 | `sliceDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1495 | `isZeroDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1499 | `makeSignedDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1507 | `copySignedDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1511 | `releaseSignedDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1515 | `addSignedDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1540 | `multiplySignedDecimalLimbsSmall` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1550 | `signedLinearCombination` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1580 | `multiplyDecimalLimbsBasecase` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1603 | `addShiftedDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1622 | `multiplyDecimalLimbsKaratsuba` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1656 | `evaluateToom4` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1671 | `multiplyDecimalLimbsToom4` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1746 | `multiplyDecimalLimbsBlocked` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1761 | `multiplyDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1776 | `divideDecimalLimbs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1885 | `parseDecimalParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1954 | `copyPreciseExponent` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 1966 | `makePrecise` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2077 | `preciseParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2125 | `exponentDifference` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2146 | `preciseOrder` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2170 | `comparePreciseMagnitude` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2183 | `comparePreciseParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2193 | `comparePreciseOperands` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2197 | `preciseAddOperands` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2303 | `preciseMultiplyOperands` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2347 | `preciseDivideOperands` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2447 | `preciseScientificParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2459 | `preciseToString` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2513 | `precisePowerInteger` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2558 | `addScientificParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2642 | `finishWideOperand` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2660 | `addNativeWide` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2720 | `addInternal` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2792 | `multiplyExponentByInteger` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2831 | `multiplyScientificParts` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2879 | `multiplyNativeWide` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 2948 | `multiplyInternal` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3033 | `compareInternal` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3087 | `parseDecimal` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3125 | `parseExponent` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3135 | `assertValidValue` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3147 | `CodeNum.new` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3154 | `CodeNum.fromScientific` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3184 | `CodeNum.parse` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3231 | `CodeNum.fromInteger` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3238 | `CodeNum.withPrecision` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3250 | `CodeNum.add` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3267 | `CodeNum.sub` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3284 | `CodeNum.mul` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3303 | `CodeNum.div` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3322 | `CodeNum.pow` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3417 | `CodeNum.compare` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3424 | `CodeNum.abs` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3447 | `CodeNum.log10` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3480 | `CodeNum.toNumber` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3543 | `CodeNum.toString` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3592 | `CodeNum.encode` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3622 | `CodeNum.decode` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3684 | `CodeNum.createRegister` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3699 | `CodeNum.readRegister` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3707 | `CodeNum.addInto` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3721 | `CodeNum.subInto` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3735 | `CodeNum.mulInto` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3749 | `CodeNum.divInto` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3762 | `CodeNum.isPrecise` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3766 | `CodeNum.wasRounded` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3772 | `CodeNum.isWide` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3780 | `CodeNum.isFinite` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |
| 3796 | `CodeNum.sign` | retain | Keep CodeNum as an optional independently installed numeric codec; RecordStore must not require it at startup or by default. |

<caption> 3828 lines; 112671 UTF-8 characters; 140 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/CodeNumFormatter.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 41 | `resolve_api` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |
| 74 | `finite` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |
| 78 | `resolve_options` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |
| 110 | `trim_decimal_zeros` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |
| 118 | `format_scaled` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |
| 128 | `to_value` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |
| 146 | `Formatter.to_value` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |
| 150 | `Formatter.format` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |
| 215 | `Formatter.getSuffixes` | compatibility wrapper | Display formatting belongs to the optional CodeNum application adapter. |

<caption> 220 lines; 6747 UTF-8 characters; 9 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/CodeNumValue.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 46 | `is_supported_format_version` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 53 | `is_finite` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 57 | `resolve_api` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 99 | `resolve_formatter` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 116 | `is_legacy` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 123 | `is_code_num_value` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 138 | `serialize_value` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 163 | `try_decode_code_num` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 176 | `legacy_integer_to_value` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 192 | `legacy_results_equal` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 207 | `is_unsafe_legacy_result` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 251 | `is_exact_legacy_log10` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 261 | `legacy_node_to_value` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 436 | `alyanum_base_to_value` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 503 | `make_legacy` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 512 | `decode_serialized_impl` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 593 | `decode_serialized` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 601 | `CodeNumValue.is_unsupported_version` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 626 | `inspect_code_num_payload` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 637 | `CodeNumValue.inspect_serialized` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 661 | `CodeNumValue.normalize_serialized` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 672 | `CodeNumValue.is_serialized` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 676 | `CodeNumValue.normalize` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 697 | `CodeNumValue.is_value` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 704 | `CodeNumValue.encode` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 708 | `CodeNumValue.decode` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 716 | `legacy_integer_display` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 729 | `format_legacy_node` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 798 | `CodeNumValue.format` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 819 | `CodeNumValue.new` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 829 | `expect_string_value` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 836 | `CodeNumValue.get` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 841 | `CodeNumValue.set` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |
| 846 | `CodeNumValue.toString` | compatibility wrapper | Optional StringValue persistence codec; keep compatibility external to the core's two-module package. |

<caption> 851 lines; 26254 UTF-8 characters; 34 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/IntegerInfinityValue.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 12 | `resolve_rounding` | compatibility wrapper | Optional app-facing NumberValue normalization; not required by core persistence. |
| 24 | `normalize` | compatibility wrapper | Optional app-facing NumberValue normalization; not required by core persistence. |
| 51 | `IntegerInfinityValue.normalize` | compatibility wrapper | Optional app-facing NumberValue normalization; not required by core persistence. |
| 59 | `IntegerInfinityValue.new` | compatibility wrapper | Optional app-facing NumberValue normalization; not required by core persistence. |

<caption> 126 lines; 2706 UTF-8 characters; 4 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/PlayerData.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| - | No named function declarations | compatibility wrapper | Convenience entry point delegates to PlayerDataCore; keep only as an app-owned example if needed. |

<caption> 7 lines; 115 UTF-8 characters; 0 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/PlayerDataCore.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 61 | `get_codenum_value_factory` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 69 | `is_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 72 | `normalize` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 75 | `is_serialized` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 78 | `inspect_serialized` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 83 | `format` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 86 | `new` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 89 | `is_unsupported_version` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 93 | `normalize_serialized` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 108 | `get_codenum_formatter` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 186 | `define_data_field` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 210 | `define_leaderstat` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 222 | `validate_number_format_options` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 297 | `resolve_rounding` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 309 | `normalize_integer_infinity` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 317 | `numeric_values_equal` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 321 | `data_values_equal` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 328 | `field_value_is_valid` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 349 | `encode_field_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 363 | `normalize_serialized_codenum` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 378 | `decode_stored_field_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 404 | `normalize_runtime_field_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 423 | `_encode_player_data` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 531 | `resolve_key` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 535 | `validate_player_data` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 562 | `normalize_player_data` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 609 | `should_warn_result` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 627 | `new` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 669 | `format_native_number` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 679 | `configure_advanced_scheduler` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 785 | `new_int_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 793 | `new_number_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 801 | `new_string_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 809 | `new_bool_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 817 | `new_folder` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 825 | `set_load_status` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 831 | `record_is_open` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 838 | `is_retryable_load_result` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 845 | `load_retry_delay` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 849 | `diagnostic_field` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 857 | `log_load_failure` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 925 | `make_player_kick_message` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 964 | `merge_pending` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 981 | `flush_pending_changes` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1113 | `schedule_pending_flush` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1128 | `request_recovery_flush` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1137 | `queue_value_change` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1176 | `assign_backing_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1196 | `connect_persistent_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1288 | `create_codenum_backing_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1344 | `create_leaderstats` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1585 | `find_cached_player_child` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1623 | `find_player_value_instance` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1642 | `normalize_set_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1665 | `assign_player_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1683 | `mutation_backpressure_reason` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1704 | `set_player_value` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1751 | `resolve_session_record` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1779 | `get_player_status` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1830 | `normalize_transaction_data` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1864 | `sync_transaction_values` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1923 | `transact_player` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 1971 | `guarded_reducer` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2006 | `get_transaction_status` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2033 | `close_record` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2046 | `deferred_close_is_terminal` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2051 | `finish_deferred_close` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2073 | `start_deferred_close` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2163 | `setup_player` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2190 | `validator` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2193 | `on_event` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2417 | `remove_player` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2485 | `start` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2512 | `shutdown` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2574 | `Start` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2577 | `Shutdown` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2580 | `Set` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2583 | `GetStatus` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2586 | `Transact` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |
| 2595 | `GetTransactionStatus` | compatibility wrapper | Player/leaderstats lifecycle is application integration, not a core dependency; preserve app behavior in an example or external adapter. |

<caption> 2610 lines; 86812 UTF-8 characters; 80 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/PlayerDataErasure.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 50 | `valid_user_id` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 55 | `valid_text` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 59 | `make_profile_key` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 63 | `new` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 120 | `resolve_key` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 124 | `kick_active_player` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 141 | `dependencies_clear` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 166 | `inventory` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 195 | `fence_user` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 226 | `redact_or_delete_if_generation` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |

<caption> 300 lines; 12743 UTF-8 characters; 10 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/PlayerDataErasureManifestBinding.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 54 | `valid_text` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 59 | `finite_positive` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 63 | `exact_fields` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 70 | `dense_array` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 88 | `profile_prefix` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 110 | `normalize_runtime` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |
| 146 | `ErasureBinding.bind` | delete | Application-specific user-data inventory, writer fencing, and erasure orchestration are not part of the two-module storage core; preserve an app-owned integration outside the package if deployed. |

<caption> 298 lines; 12324 UTF-8 characters; 7 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/PurchaseAuthorityMigrationRunner.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 114 | `valid_text` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 118 | `valid_cursor` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 123 | `nonnegative_integer` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 132 | `valid_digest` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 136 | `positive_integer` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 141 | `valid_last_purchase_tuple` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 157 | `compute_inventory_digest` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 192 | `copy_checkpoint` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 216 | `valid_checkpoint` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 282 | `same_checkpoint` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 305 | `normalize_config` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 364 | `MigrationRunner.ComputeInventoryDigest` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 368 | `MigrationRunner.new` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 371 | `read_checkpoint` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 403 | `persist_checkpoint` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 435 | `result` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 457 | `runner:GetStatusAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 481 | `runner:RunBatchAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |

<caption> 754 lines; 31620 UTF-8 characters; 18 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/PurchaseDataStoreAuthority.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 78 | `valid_text` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 82 | `positive_integer` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 87 | `finite_timestamp` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 91 | `valid_generation` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 96 | `valid_sha256_digest` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 106 | `digest` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 120 | `valid_outcome` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 124 | `copy_record` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 135 | `read_row` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 220 | `make_record` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 243 | `make_native_store` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 245 | `has_budget` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 266 | `run_request` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 281 | `adapter:GetAsyncFresh` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 292 | `adapter:UpdateAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 307 | `normalize_options` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 367 | `PurchaseDataStoreAuthority.new` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 369 | `validate_identity` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 378 | `key_for` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 381 | `read_status` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 389 | `update` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 413 | `ClaimAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 430 | `CommitAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 459 | `GetStatusAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 464 | `GetErasureLocatorAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 488 | `EraseRetainFenceAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 600 | `BackfillAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |

<caption> 625 lines; 25026 UTF-8 characters; 27 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/PurchaseEntitlementDataStoreAuthority.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 76 | `valid_text` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 81 | `positive_integer` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 86 | `valid_revision` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 91 | `finite_timestamp` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 95 | `entitlement_key_material` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 99 | `digest` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 103 | `validate_erasure_tombstone` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 167 | `copy_record` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 181 | `parse_record` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 213 | `make_record` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 236 | `result` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 244 | `create_native_adapter` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 246 | `get_options` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 252 | `adapter:GetAsyncFresh` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 259 | `adapter:UpdateAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 269 | `normalize_options` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 323 | `check_budget` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 333 | `call_store` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 352 | `read_fresh` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 361 | `update` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 371 | `normalized_input` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 390 | `row_for_identity` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 403 | `result_from_row` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 464 | `AuthorityModule.new` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 467 | `key_for` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 471 | `run_write` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 544 | `self:ReserveAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 553 | `self:CommitAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 559 | `self:BackfillAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 565 | `self:GetStatusAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 574 | `self:GetErasureLocatorAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 602 | `self:EraseRetainFenceAsync` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 628 | `make_tombstone` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |

<caption> 706 lines; 28032 UTF-8 characters; 33 named declarations; 0 total `function` keyword tokens. </caption>

### `src/PlayerDataInitializer/PurchaseEntitlementReceiptCoordinator.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 41 | `valid_text` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 46 | `positive_integer` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 51 | `decision` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 55 | `validate_receipt` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 71 | `validate_purchase_record` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 96 | `authority_method` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 108 | `confirm_purchase_status` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 117 | `claim_purchase` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 129 | `confirm_purchase_commit` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 151 | `normalize_entitlement_result` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 161 | `entitlement_matches` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 173 | `read_entitlement_status` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 195 | `reserve_entitlement` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 224 | `commit_entitlement` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 254 | `process_receipt` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 360 | `Coordinator.new` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 405 | `instance:HandlesProduct` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |
| 410 | `instance:Process` | delete | PurchaseId authorities, entitlement ledgers, purchase migration, and receipt coordination are domain/business workflows; move to an app-owned purchase package if used, not into RecordStore. |

<caption> 417 lines; 17793 UTF-8 characters; 18 named declarations; 0 total `function` keyword tokens. </caption>
