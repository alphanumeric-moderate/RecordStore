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

<caption> 3828 lines; 112671 UTF-8 characters; 140 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 220 lines; 6747 UTF-8 characters; 9 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 851 lines; 26254 UTF-8 characters; 34 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/IntegerInfinityValue.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 12 | `resolve_rounding` | compatibility wrapper | Optional app-facing NumberValue normalization; not required by core persistence. |
| 24 | `normalize` | compatibility wrapper | Optional app-facing NumberValue normalization; not required by core persistence. |
| 51 | `IntegerInfinityValue.normalize` | compatibility wrapper | Optional app-facing NumberValue normalization; not required by core persistence. |
| 59 | `IntegerInfinityValue.new` | compatibility wrapper | Optional app-facing NumberValue normalization; not required by core persistence. |

<caption> 126 lines; 2706 UTF-8 characters; 4 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/PlayerData.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| - | No named function declarations | compatibility wrapper | Convenience entry point delegates to PlayerDataCore; keep only as an app-owned example if needed. |

<caption> 7 lines; 115 UTF-8 characters; 0 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 2610 lines; 86812 UTF-8 characters; 80 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 300 lines; 12743 UTF-8 characters; 10 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 298 lines; 12324 UTF-8 characters; 7 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 754 lines; 31620 UTF-8 characters; 18 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 625 lines; 25026 UTF-8 characters; 27 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 706 lines; 28032 UTF-8 characters; 33 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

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

<caption> 417 lines; 17793 UTF-8 characters; 18 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/PurchaseEntitlementReceiptHandler.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 18 | `not_processed_yet` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 22 | `Handler.new` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |

<caption> 67 lines; 2271 UTF-8 characters; 2 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/PurchaseInventoryManifest.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 96 | `valid_text` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 101 | `nonnegative_integer` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 106 | `positive_timestamp` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 110 | `valid_checkpoint_last_tuple` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 126 | `valid_digest` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 135 | `exact_fields` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 142 | `dense_string_array` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 170 | `PurchaseManifest.validate` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 246 | `PurchaseManifest.verify_import_source` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 259 | `PurchaseManifest.bind_runner_config` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 316 | `verify_complete_inventory` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 350 | `PurchaseManifest.verify_completion` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |

<caption> 435 lines; 17975 UTF-8 characters; 12 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/PurchaseReceiptProcessor.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 113 | `ledger_rejection_status` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 121 | `normalize_config` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 218 | `emit_diagnostic` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 245 | `is_positive_integer` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 253 | `copy_product_reducers` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 276 | `invoke_purchase_authority` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 303 | `validate_authority_record` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 321 | `authority_commit_is_confirmed` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 328 | `create_handler` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 441 | `transaction_reducer` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 446 | `ledger_result` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 522 | `defer_for_permanent_ledger` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 553 | `acknowledge_committed_receipt` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 638 | `backfill_permanent_ledger` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 762 | `get_marker` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 770 | `apply_one` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 781 | `transaction_reducer` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 782 | `marker` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 895 | `backfill_external_authority` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 971 | `apply_one` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 1018 | `PurchaseReceiptProcessor.new` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 1021 | `CreateHandler` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 1025 | `BackfillPermanentLedgerAsync` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |
| 1028 | `BackfillExternalAuthorityAsync` | delete | Purchase/receipt/entitlement domain workflow; externalize to app-owned purchase integration rather than embedding in RecordStore. |

<caption> 1036 lines; 42279 UTF-8 characters; 24 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStore.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 100 | `finite` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 104 | `valid_text` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 108 | `bounded_integer` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 115 | `new_sample_window` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 119 | `append_sample` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 131 | `sample_window_values` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 140 | `sample_window_p95` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 154 | `key_count` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 160 | `copy` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 177 | `new_scheduler_selection_scratch` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 204 | `copy_bounded` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 207 | `visit` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 240 | `estimate_dimensions` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 266 | `uses_critical_reserve` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 270 | `noncritical_queue_capacity` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 276 | `new_governor` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 279 | `now_ms` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 282 | `operation_metric_key` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 332 | `policy_valid` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 419 | `governor:SetPolicy` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 463 | `governor:Observe` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 499 | `admission_response` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 520 | `admission_decision` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 716 | `governor:CanAdmit` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 720 | `governor:Admit` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 757 | `governor:Release` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 782 | `governor:AcquireRetryToken` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 814 | `governor:ObserveRequestBudgets` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 821 | `governor:RefreshRequestBudgets` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 827 | `calculate_batch_size` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 843 | `governor:ChooseBatchSize` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 846 | `selected_batch_size` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 898 | `heap_less` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 903 | `heap_push` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 913 | `heap_pop` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 931 | `push_wake_event` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 943 | `rebuild_queue_wake_heap` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 961 | `index_item_wake_events` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 973 | `rebuild_due_heap` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 978 | `governor:ScheduleDue` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 992 | `governor:PopDue` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1010 | `governor:NextDueAt` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1018 | `index_dependency_waiters` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1039 | `unregister_dependency_waiters` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1051 | `notify_dependency_waiters` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1068 | `dependencies_ready` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1071 | `retain_dependencies` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1076 | `release_dependencies` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1098 | `scheduled_lane` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1104 | `item_priority` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1108 | `record_wait_sample` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1140 | `inherit_ready_prerequisites` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1169 | `item_precedes` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1181 | `estimated_service_time_ms` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1194 | `effective_cost` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1214 | `lane_key` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1221 | `component` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1230 | `decrement_drr_lane_count` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1240 | `remove_drr_lane_membership` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1246 | `refresh_drr_lane_membership` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1264 | `rebuild_drr_inheritance_heap` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1281 | `index_drr_inheritance_expiry` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1298 | `expire_drr_inheritance` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1321 | `choose_index` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1649 | `compact_queue_storage` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1669 | `maybe_compact_queue_storage` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1680 | `scheduler_index_compaction_limit` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1683 | `terminal_preflight_compaction_limit` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1686 | `operation_metric_preflight_compaction_limit` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1689 | `compact_terminal_preflight_order` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1710 | `add_terminal_preflight_tracking` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1721 | `remove_terminal_preflight_tracking` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1733 | `rebuild_terminal_preflight_order` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1756 | `refresh_terminal_preflight_requirement` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1772 | `compact_operation_metric_preflight_order` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1793 | `add_operation_metric_preflight` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1806 | `remove_operation_metric_preflight` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1815 | `drain_operation_metric_preflight` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1837 | `append_queued_item` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1849 | `remove_queued_item` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 1866 | `governor:Enqueue` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2003 | `retry_heap_precedes` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2007 | `retry_heap_swap` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2014 | `retry_heap_sift_up` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2023 | `retry_heap_sift_down` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2036 | `index_retry_item` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2063 | `unindex_retry_item` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2092 | `clear_admission_preflight` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2097 | `governor:CancelQueued` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2118 | `governor:TakeNext` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2270 | `governor:NextQueuedDueAt` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2283 | `governor:NextWakeAt` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2303 | `governor:Reschedule` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2350 | `terminal_dependency_referenced` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2353 | `prune_history_order` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2393 | `prune_terminal_history` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2404 | `remember_terminal` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2412 | `make_shadow_state` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2459 | `governor:MarkCompleted` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2524 | `governor:ShadowNext` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2530 | `governor:ShadowDecision` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2555 | `governor:Replay` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2556 | `invalid_trace` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2649 | `read_record_stats` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2654 | `governor:GetDurabilitySLO` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2680 | `governor:GetContentionDiagnostics` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2684 | `governor:OldestEligibleAgeMs` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2699 | `governor:LeaseRenewalAdvice` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2700 | `p95_for` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2715 | `governor:Stats` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2731 | `percentile` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2783 | `get_task_api` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2795 | `spawn_scheduled` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2800 | `delay_scheduled` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2806 | `cancel_scheduled` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2814 | `new_dispatcher` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2839 | `now_ms` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2844 | `schedule_wake_at` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2861 | `schedule_next_wake` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2872 | `safe_result_copy` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2880 | `invoke_completion` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2889 | `classify_outcome` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2918 | `record_outcome` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2924 | `retry_due` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2966 | `terminal_result` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 2973 | `finish_scheduled_item` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3045 | `dispatcher:CancelQueued` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3071 | `dispatch_one` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3165 | `kick_dispatcher` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3197 | `dispatcher:Schedule` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3334 | `dispatcher:Kick` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3338 | `dispatcher:SetPolicy` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3343 | `dispatcher:Stats` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3348 | `percentile` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3366 | `dispatcher:Close` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3380 | `create_governor` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3384 | `create_dispatcher` | rewrite | Scheduler/governor/dispatcher implementation; Task 7. Preserve critical lease/save/release capacity, bounded admission and shutdown invariants. |
| 3498 | `task_api` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3516 | `spawn_scheduled` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3520 | `wait_scheduled` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3532 | `is_finite` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3536 | `valid_text` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3540 | `as_dict` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3547 | `clone_json` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3566 | `canonical` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3631 | `digest` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3643 | `now_default` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3653 | `ok` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3662 | `storage_error_code` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3669 | `clone_owner` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3678 | `valid_owner` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3703 | `same_owner` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3712 | `result_route_key` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3721 | `route_shard` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3726 | `prefix_for_kind` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3733 | `locate_slot` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3741 | `clone_dict` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3745 | `has_row` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3759 | `MailboxV2.new` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3857 | `MailboxV2._check_activation` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3873 | `MailboxV2._now` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3881 | `MailboxV2._guid` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3904 | `MailboxV2._encode_size` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3917 | `MailboxV2._get` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3927 | `MailboxV2._get_fresh` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3941 | `MailboxV2._update` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3957 | `MailboxV2._route_key` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3971 | `MailboxV2._legacy_route_key` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3975 | `MailboxV2._route_from_public_id` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3983 | `MailboxV2._manifest_key` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3988 | `MailboxV2._segment_key` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3993 | `MailboxV2._registry_key` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 3997 | `MailboxV2._fresh_manifest` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4011 | `MailboxV2._get_manifest` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4067 | `MailboxV2._set_slot_state` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4097 | `MailboxV2._finish_allocation` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4155 | `MailboxV2._reclaim_slot` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4162 | `release_draining_slot` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4187 | `rows_are_safe` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4323 | `MailboxV2._open_segment` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4442 | `MailboxV2._set_registry_entry` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4494 | `MailboxV2._get_registry_entry` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4513 | `MailboxV2._reserve` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4604 | `MailboxV2._update_message` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4649 | `MailboxV2._record_snapshot` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4676 | `valid_scheduling_record` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4736 | `MailboxV2._ordering_route` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4740 | `valid_ordering_routes` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4766 | `MailboxV2._ensure_ordering_slot` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4840 | `MailboxV2._release_ordering_slot` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4897 | `MailboxV2._reserve_replay_ordering_slot` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 4985 | `MailboxV2._ensure_replay_ordering_sequence` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5025 | `MailboxV2._ordering_blocked` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5089 | `MailboxV2._reservation_row` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5097 | `MailboxV2._append_at_locator` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5179 | `MailboxV2._append_index` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5196 | `MailboxV2._contains_index_row` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5203 | `MailboxV2._locator_from_entry` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5215 | `MailboxV2._resume_reservation` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5419 | `publish_after_enqueue` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5436 | `MailboxV2.BindWakeups` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5444 | `MailboxV2.SetLeaseRenewalScheduler` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5455 | `MailboxV2.GetOwner` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5459 | `MailboxV2.GetActiveRecord` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5463 | `verify_active_record` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5511 | `MailboxV2.EnqueueAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5608 | `make_legacy_import_request` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5745 | `legacy_import_status` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5767 | `MailboxV2.ImportLegacyAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5805 | `MailboxV2.ImportLegacyDeadLetterAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5887 | `MailboxV2.GetDeliveryAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5924 | `MailboxV2._rows` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 5964 | `MailboxV2.GetQueueAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6042 | `MailboxV2._finish_acknowledgement` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6071 | `MailboxV2._finish_dead_letter` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6131 | `MailboxV2._claim` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6252 | `MailboxV2.RenewClaimAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6326 | `MailboxV2._complete_claim` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6352 | `MailboxV2._retry_claim` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6410 | `process_next_internal` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6471 | `renew_for_handler` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6532 | `is_cancelled` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6533 | `cancellation_reason` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6566 | `MailboxV2.ProcessNextAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6578 | `MailboxV2.RecoverAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6735 | `MailboxV2.GetDeadLettersAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6784 | `MailboxV2.ReplayDeadLetterAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6857 | `MailboxV2.DiscardDeadLetterAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6881 | `MailboxV2.GetStatsAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6958 | `MailboxV2.ReclaimAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6966 | `MailboxV2.MaintenanceAsync` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 6976 | `finish` | delete | Embedded Mailbox V2 durable queue implementation; explicit removal target in Task 9. Remove associated public APIs and storage writers, not persisted evidence blindly. |
| 7040 | `MockStore.new` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7059 | `MockStore.GetAsync` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7064 | `MockStore.GetAsyncFresh` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7069 | `MockStore.UpdateAsync` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7108 | `MockStore.RemoveAsync` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7113 | `MockStore.FailNextUpdate` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7118 | `MockStore.ReplayNextUpdate` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7122 | `MockStore.FailUpdateAt` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7130 | `MockStore:DelayNextUpdateBy` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7137 | `MockStore:DelayUpdateForKey` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7145 | `MailboxV2.MockStore` | retain | MockStore/test support; keep only where needed for deterministic tests, with production exposure reviewed. |
| 7226 | `normalize_result_code` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 7290 | `normalize_handoff_status` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 8068 | `now_unix` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8072 | `session_now_unix` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8079 | `queue_now_unix` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8083 | `now_local` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8087 | `resolve_operation_deadline` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8098 | `run_validator` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8131 | `run_migration` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8169 | `run_legacy_decoder` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8213 | `clone_metadata` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8224 | `clone_user_ids` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8235 | `normalize_user_ids` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8264 | `validate_metadata` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8303 | `validate_value_shape` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8310 | `visit` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8387 | `make_backend_metadata` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8402 | `backend_metadata_matches` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8430 | `copy_value` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8441 | `clone` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8563 | `prepared_envelope_cache._copy_value_with_depth` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8577 | `encode_non_finite_numbers` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8583 | `encode` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8663 | `restore_non_finite_numbers` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8813 | `empty` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8822 | `clone` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8829 | `validate` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8938 | `canonicalize` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8941 | `visit` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 8995 | `stable_event_id` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9021 | `encode_envelope_for_storage` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9053 | `encode_backend_update_value` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9076 | `prepared_envelope_cache._validate_serialized_size` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9095 | `validate_value` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9141 | `prepared_envelope_cache._copy_with_shape` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9174 | `validate_store_identity` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9190 | `hash_topic` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9203 | `make_message_topic` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9207 | `make_queue_key_legacy` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9211 | `hash_sdbm` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9226 | `make_queue_key_v2` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9231 | `make_queue_owner` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9239 | `retry_delay` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9244 | `is_retryable_result` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9263 | `get_diagnostic_code` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9268 | `observe` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9310 | `scheduler_rollout_bucket` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9320 | `scheduler_activation.refresh_durability_risk` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9375 | `append_change_event` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9395 | `diff_change_events` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9449 | `change_event_path_before` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9463 | `enqueue_change_observation` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9557 | `budget_available` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9567 | `acquire_slot` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9578 | `release_slot` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9582 | `acquire_request` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9614 | `backend_info_from_key_info` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9645 | `make_mock_store_id` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9649 | `get_mock_store` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9659 | `make_backend` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9669 | `backend_get` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9708 | `mock_write_version` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9744 | `backend_update` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9855 | `get_string_field` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 9861 | `parse_envelope` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10242 | `matches_session` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10246 | `apply_migrations` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10271 | `update_local_from_envelope` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10296 | `make_durable_snapshot` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10314 | `clone_durable_snapshot` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10335 | `snapshot_from_envelope` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10360 | `validate_envelope` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10382 | `decode_legacy_read` | rewrite | Core envelope codec, key/identity helpers, and storage validation; Tasks 4–6. Keep legacy parsers/fail-closed future-version checks. |
| 10406 | `make_queue_envelope` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10419 | `parse_queue_messages` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10520 | `parse_queue_envelope` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10642 | `parse_legacy_queue_envelope` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10646 | `read_queue_after_update` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10673 | `queue_item_to_public` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10686 | `dead_letter_to_public` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10703 | `legacy_queue_retirement_status` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10739 | `ensure_legacy_queue_clear` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10807 | `queue_backend_for_state` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10827 | `queue_size_error` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10860 | `mailbox_v2_migration_context` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10896 | `has_reserved_mailbox_v2_ids` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10908 | `inspect_mailbox_v2_freeze_marker` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 10977 | `build_mailbox_v2_freeze_candidate` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11039 | `begin_mailbox_v2_migration_internal` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11083 | `get_mailbox_v2_migration_status_internal` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11105 | `get_mailbox_v2_migration_source_page_internal` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11174 | `mailbox_v2_migration_api` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11176 | `begin_mailbox_v2_migration_async` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11184 | `get_mailbox_v2_migration_status_async` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11192 | `get_mailbox_v2_migration_source_page_async` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11205 | `normalize_queue_error` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11210 | `claim_queue_message` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11328 | `acknowledge_queue_message` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11393 | `enqueue_internal` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11501 | `dead_letter_queue_message` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11611 | `process_queue_internal` | delete | Legacy durable per-profile queue, queue envelopes, V3 import/retirement and queue processing; remove as part of removing durable mailbox/wakeup paths, with safe storage retirement documented. |
| 11748 | `disconnect_message_subscription` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11764 | `messaging_enabled` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11768 | `takeover_enabled` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11772 | `encode_message_payload` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11785 | `publish_record_message` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11816 | `decode_message` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11835 | `cache_takeover_status` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11856 | `publish_handoff_ack` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11864 | `handle_message` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 11988 | `subscribe_record` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 12006 | `request_takeover` | rewrite | Per-profile MessagingService topic/subscription/takeover and handler code; replace with bounded fixed-shard advisory transport in Task 8. |
| 12075 | `update_state_metadata_from_info` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12083 | `save_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12336 | `RecordStore.read_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12373 | `list_versions_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12475 | `RecordStore.list_versions_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12479 | `get_version_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12563 | `RecordStore.get_version_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12570 | `get_version_at_time_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12636 | `RecordStore.get_version_at_time_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12704 | `finite_erasure_number` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12708 | `valid_erasure_user_id` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12714 | `valid_quarantine_text` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12718 | `result_code_or_unknown` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12722 | `user_ids_include` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12730 | `parse_erasure_fence` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12793 | `parse_quarantine_fence` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12890 | `quarantine_status_from_marker` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12921 | `get_quarantine_fence_status_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12990 | `preserve_update_metadata` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 12995 | `quarantine_profile_writes_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13105 | `mark_quarantine_release_pending_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13176 | `release_quarantine_fence_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13238 | `get_erasure_status_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13326 | `erase_user_data_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13497 | `purge_erased_versions_internal` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13650 | `RecordStore.get_quarantine_fence_status_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13659 | `RecordStore.quarantine_profile_writes_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13676 | `RecordStore.mark_quarantine_release_pending_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13693 | `RecordStore.release_quarantine_fence_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13706 | `RecordStore.get_erasure_status_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13716 | `RecordStore.erase_user_data_async` | rewrite | Persistence writes, save, version history, quarantine and erasure fence paths; preserve the safety properties that remain in scope, isolate app-specific features. |
| 13730 | `RecordStore.purge_erased_versions_async` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 13753 | `data_values_equal` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 13798 | `mark_dirty` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 13804 | `track_external_data_mutation` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 13884 | `sync_public` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 13943 | `subscribe_changes` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 13956 | `Disconnect` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 13967 | `get_last_error_info` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 13988 | `get_handoff` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14005 | `get_key` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14010 | `get_state` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14015 | `get_revision` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14020 | `get_generation` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14025 | `is_open` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14030 | `get_backend_info` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14051 | `get_data` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14063 | `get_last_saved` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14071 | `is_dirty` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14083 | `scheduler_activation.mutation_backpressure_reason` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14103 | `can_mutate` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14124 | `get_durability_status` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14196 | `RecordStore.get_health_snapshot` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14239 | `get_user_ids` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14247 | `set_user_ids` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14286 | `add_user_id` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14300 | `remove_user_id` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14318 | `get_metadata` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14326 | `set_metadata` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14366 | `update_metadata` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14428 | `touch` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14448 | `update` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14535 | `reconcile` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14561 | `inspect_template` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14567 | `visit` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14712 | `reconcile_value` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14780 | `message` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14812 | `mailbox_bound_for_state` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14844 | `map_mailbox_v2_result` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14867 | `mailbox_store_adapter` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14884 | `check_key` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14892 | `adapter:GetAsync` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14908 | `adapter:GetAsyncFresh` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14926 | `adapter:UpdateAsync` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14949 | `GetUserIds` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 14952 | `GetMetadata` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15009 | `get_identity` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15020 | `get_mailbox_owner` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15032 | `enqueue` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15055 | `process_queue` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15063 | `get_queue` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15137 | `process_queue_v2` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15207 | `bind_mailbox_v2_async` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15274 | `get_dead_letters` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15318 | `claim_dead_letter` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15422 | `replay_dead_letter` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15526 | `discard_dead_letter` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15604 | `close_record` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15614 | `delete_record` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15795 | `verify_snapshot_write` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15811 | `verify_release_write` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15830 | `verify_open_write` | rewrite | Record read/mutation/metadata/session-facing methods; audit cloning, validation, error handling and aliases in Task 6. |
| 15843 | `open_internal` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 15844 | `recover_corrupt_history` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16423 | `renew_internal` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16627 | `required_recovery_lease_margin` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16634 | `reconcile_unknown_release_internal` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16649 | `retry` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16657 | `stop` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16666 | `is_confirmed_release` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16673 | `confirm_release` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16856 | `reconcile_unknown_internal` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16873 | `retry` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16881 | `stop` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16890 | `confirm` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16942 | `matches_recovered_lease` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 16960 | `finish_lease_recovery` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 17010 | `reacquire_expired_lease` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 17380 | `detach_public_data_for_release` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 17412 | `close_internal` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 17629 | `complete_deferred_takeover_work` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 17647 | `complete_deferred_takeover` | rewrite | Open, lease renewal, unknown-write reconciliation, takeover and close lifecycle; Task 4–5, high-risk path. |
| 17656 | `save` | rewrite | Save/close entry points and record construction; Task 4–6. |
| 17666 | `stats` | rewrite | Save/close entry points and record construction; Task 4–6. |
| 17700 | `open` | rewrite | Save/close entry points and record construction; Task 4–6. |
| 17710 | `make_record` | rewrite | Save/close entry points and record construction; Task 4–6. |
| 17854 | `TransactAsync` | delete | Public generic business transaction/inbox/outbox API; explicit removal target. Core persistence operation IDs/reconciliation remain. |
| 17859 | `GetTransactionStatusAsync` | delete | Public generic business transaction/inbox/outbox API; explicit removal target. Core persistence operation IDs/reconciliation remain. |
| 17862 | `ApplyInboxAsync` | delete | Public generic business transaction/inbox/outbox API; explicit removal target. Core persistence operation IDs/reconciliation remain. |
| 17867 | `CommitWithOutboxAsync` | delete | Public generic business transaction/inbox/outbox API; explicit removal target. Core persistence operation IDs/reconciliation remain. |
| 17872 | `GetOutboxAsync` | delete | Public generic business transaction/inbox/outbox API; explicit removal target. Core persistence operation IDs/reconciliation remain. |
| 17877 | `DispatchOutboxAsync` | delete | Public generic business transaction/inbox/outbox API; explicit removal target. Core persistence operation IDs/reconciliation remain. |
| 17882 | `PruneOutboxAsync` | delete | Public generic business transaction/inbox/outbox API; explicit removal target. Core persistence operation IDs/reconciliation remain. |
| 17911 | `now_ms` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17913 | `get_record_stats` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17918 | `get_request_budgets` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17932 | `now_ms` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17936 | `apply_scheduler_activation` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17950 | `scheduler_owner_id` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17951 | `component` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17957 | `scheduled_state_slot` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17966 | `enqueue_state_work` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 17985 | `options.on_complete` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18037 | `install_mailbox_renewal_scheduler` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18104 | `RecordStore.configure_scheduler_policy` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18109 | `RecordStore.configure_scheduler_rollout` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18135 | `RecordStore.set_scheduler_enabled` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18142 | `RecordStore.schedule_work` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18180 | `RecordStore.get_scheduler_snapshot` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18199 | `RecordStore.compare_scheduler_shadow` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18203 | `RecordStore.replay_scheduler_trace` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18220 | `now_ms` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18221 | `advance_ms` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18237 | `scheduler_activation.scheduled_autosave_priority` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18252 | `run_scheduled_record_work` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18368 | `run_scheduled_recovery` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18404 | `scheduler_activation.run_unscheduled_takeover` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18413 | `scheduler_activation.run_unscheduled_renewal` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18427 | `scheduler_activation.run_unscheduled_autosave` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18441 | `scheduler_activation.run_unscheduled_messaging` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18452 | `scheduler_activation.run_unscheduled_queue_poll` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18469 | `scheduler_activation.run_unscheduled_record_work` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18479 | `scheduler_activation.prepare_durability_first_deadline` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18494 | `scheduler_activation.process_active_record` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18508 | `scheduler_activation.process_recovery_record` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18527 | `start_scheduler` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18553 | `RecordStore.shutdown` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18592 | `schedule` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18600 | `is_enabled` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18603 | `is_shutting_down` | rewrite | Scheduler activation, runtime scheduling, shadow selection and shutdown integration; Task 7. |
| 18618 | `pack_subtree_summary` | simplify | Patch application/copy/validation pipeline; retain only if public patch API remains in Task 2, and benchmark its hot paths. |
| 18628 | `subtree_shape_summary` | simplify | Patch application/copy/validation pipeline; retain only if public patch API remains in Task 2, and benchmark its hot paths. |
| 18632 | `subtree_minimum_encoded_bytes` | simplify | Patch application/copy/validation pipeline; retain only if public patch API remains in Task 2, and benchmark its hot paths. |
| 18637 | `datastore_size_limit_message` | simplify | Patch application/copy/validation pipeline; retain only if public patch API remains in Task 2, and benchmark its hot paths. |
| 18641 | `minimum_encoded_string_bytes` | simplify | Patch application/copy/validation pipeline; retain only if public patch API remains in Task 2, and benchmark its hot paths. |
| 18654 | `summarize_patch_value` | simplify | Patch application/copy/validation pipeline; retain only if public patch API remains in Task 2, and benchmark its hot paths. |
| 18766 | `clone_trusted_patch_value` | simplify | Patch application/copy/validation pipeline; retain only if public patch API remains in Task 2, and benchmark its hot paths. |
| 18785 | `apply_patch_operations` | simplify | Patch application/copy/validation pipeline; retain only if public patch API remains in Task 2, and benchmark its hot paths. |
| 19054 | `read_receipt` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19061 | `canonical_request` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19078 | `run_reducer` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19107 | `prepare_outbox_events` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19200 | `is_dense_transaction_array` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19214 | `merge_transaction_local_changes` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19645 | `verify_committed` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19939 | `normalize_limit` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19949 | `parse_error_code` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19960 | `sanitize_error` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19965 | `to_public_event` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 19988 | `get_entries` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 20034 | `get` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 20041 | `read_current_event` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 20064 | `classify_update_result` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 20100 | `update_event` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 20182 | `dispatch` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 20245 | `count_missing_events` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 20263 | `prune` | delete | Generic transaction receipts, inbox reducer, outbox event ledger and delivery engine; explicit removal target. Retain base envelope compatibility parsing/preservation separately. |
| 20375 | `RecordStore._internals.get_session_status_internal` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20482 | `normalize_options` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20534 | `classify_read` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20551 | `summarize_data` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20559 | `visit` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20603 | `inspect` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20670 | `diff` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20716 | `child_path` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20732 | `append_change` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20753 | `visit` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20898 | `valid_version` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20906 | `normalize_registration` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20974 | `same_registration` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 20985 | `build_graph` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21009 | `unique_paths` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21013 | `count_paths` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21039 | `register` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21066 | `normalize_preview_options` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21112 | `find_path` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21123 | `walk` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21142 | `summarize` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21150 | `path_diff` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21160 | `make_child_path` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21166 | `append` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21178 | `visit` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21227 | `preview` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21336 | `RecordStore._internals.normalize_options` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21455 | `valid_positive_number` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21458 | `valid_nonnegative_number` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21553 | `enqueue_static` | retain | Read-only diagnostics, diff/inspect and schema migration support; confirm public API value and convert remaining code to internal methods as needed. |
| 21662 | `production` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21665 | `mock` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21720 | `mock_new` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21742 | `mock_new_client` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21768 | `read_async_mock` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21805 | `list_versions_mock` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21809 | `get_version_mock` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21813 | `get_version_at_time_mock` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21817 | `mock_seed_queue_value` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21851 | `mock_get_queue_raw` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21867 | `mock_seed_record_raw` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21892 | `mock_get_record_raw` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21899 | `mock_get_erasure_status_async` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21905 | `mock_erase_user_data_async` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21914 | `mock_purge_erased_versions_async` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21923 | `mock_get_quarantine_fence_status_async` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21929 | `mock_quarantine_profile_writes_async` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21940 | `mock_mark_quarantine_release_pending_async` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21950 | `mock_release_quarantine_fence_async` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21959 | `mock_get_record_version_raw` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21969 | `mock_set_test_clock` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21977 | `mock_set_before_next_update` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 21985 | `mock_set_update_replay` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22005 | `mock_set_update_commit_then_failures` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22016 | `mock_set_get_failures` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22027 | `mock_set_update_failures` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22052 | `mock_claim_queue_message` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22071 | `mock_dead_letter_queue_message` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22079 | `RecordStore.get_server_id` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22083 | `RecordStore.is_shutting_down` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22091 | `reconcile` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22100 | `renew` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22159 | `enqueue_async` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22165 | `seed_queue_raw` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22168 | `seed_legacy_queue` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22181 | `reset` | retain | Mock/runtime test support and deterministic failure injection; keep private to tests where possible. |
| 22261 | `add32` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22269 | `word_at` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22274 | `append_u64` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22289 | `SHA256.digest` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22356 | `enqueue` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22378 | `deliver_rejection` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22429 | `defer_background` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22432 | `defer_lease_renewal` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22646 | `finite` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22650 | `integer_at_least` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22654 | `safe_integer` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22658 | `valid_text` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22662 | `base36` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22673 | `clone_payload` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22750 | `normalize_payload` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22765 | `initial_integrity` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22769 | `next_integrity` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22788 | `producer_state_digest` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22808 | `validate_producer_states` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22836 | `segment_integrity` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22841 | `new_segment` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22868 | `validate_head` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 22895 | `validate_segment` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23013 | `validate_cursor` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23031 | `copy_head` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23047 | `copy_cursor` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23061 | `datastore_get` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23071 | `datastore_update` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23081 | `datastore_remove` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23091 | `manifest_key` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23095 | `head_key` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23099 | `group_registry_key` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23103 | `segment_key` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23114 | `cursor_key` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23119 | `validate_group_registry` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23190 | `copy_group_registry` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23202 | `find_consumer_group` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23211 | `DurableStreams.new` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23274 | `client:OpenStreamAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23344 | `Stream.GetPartition` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23353 | `Stream._ReadHead` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23401 | `Stream._RefreshHead` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23405 | `Stream._ReadSegment` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23421 | `Stream._AdvanceHead` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23479 | `Stream._ReadGroupRegistry` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23494 | `Stream._AcquireMaintenanceLease` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23571 | `Stream._ReleaseMaintenanceLease` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23596 | `Stream._FenceRetentionGeneration` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23638 | `find_event` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23647 | `is_capacity_error` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23651 | `prepare_events` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23722 | `find_producer_event` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23731 | `build_segment_indexes` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23757 | `find_segment_event` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23779 | `resolve_batch` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23840 | `resolve_head_producer_retry` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 23868 | `Stream.PublishBatchAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24189 | `Stream.GetProducerSequenceAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24214 | `Stream.PublishAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24246 | `validate_lease_seconds` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24250 | `claim_result` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24269 | `same_group_configuration` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24282 | `Stream.RegisterConsumerGroupAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24312 | `finish` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24438 | `update_cursor_for_group_removal` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24480 | `Stream.RemoveConsumerGroupAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24491 | `finish` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24585 | `Stream._DeleteBelowRetentionFloor` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24641 | `sync_retention_head` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24682 | `advance_sealed_active_segment` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24697 | `Stream.PruneAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24713 | `finish` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24915 | `Stream.GetRetentionStateAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 24941 | `Stream.ClaimConsumerAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 25009 | `release_expired_claim` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 25106 | `Stream.RenewConsumerAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 25157 | `checkpoint` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 25229 | `Stream.ConsumeBatchAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 25245 | `finish` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 25377 | `Stream.ReleaseConsumerAsync` | retain | Durable Streams subsystem; not one of the explicitly removed mailbox/outbox features. Keep only if Task 2 public API inventory confirms the library should own it. |
| 25471 | `finite` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25475 | `integer_at_least` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25479 | `valid_text` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25483 | `clone_payload` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25541 | `snapshot_payload` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25551 | `notify_result` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25560 | `cancel_schedule` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25565 | `schedule_flush` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25600 | `Publisher.OpenAsync` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25689 | `Client.GetPendingCount` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25693 | `Client.Enqueue` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25733 | `Client.FlushAsync` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25787 | `Client.CloseAsync` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25849 | `finite` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25853 | `valid_text` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25857 | `integer_at_least` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25861 | `notify_result` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25870 | `cancel_poll` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25875 | `cancel_heartbeat` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25879 | `schedule_poll` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25914 | `next_backoff` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25929 | `schedule_heartbeat` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 25973 | `Worker.Open` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26096 | `Client.GetStatus` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26106 | `Client.Start` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26119 | `Client.Wake` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26134 | `Client._Poll` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26199 | `Client.StopAsync` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26249 | `finite` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26252 | `integer_at_least` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26255 | `valid_text` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26258 | `clone_payload` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26303 | `normalize_payload` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26308 | `physical_topic` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26311 | `safe_message_id` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26317 | `encode_envelope` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26332 | `TransientMessaging.new` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26353 | `Client.PublishStreamWakeup` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26368 | `Client.SubscribeStreamWakeups` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26374 | `callback` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26398 | `handle:Disconnect` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |
| 26409 | `Client.Close` | rewrite | TransientMessaging stream wakeups; replace/align with bounded fixed-shard best-effort transport and explicit lifecycle in Task 8. |

<caption> 26438 lines; 1066471 UTF-8 characters; 730 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreApplicationInventory.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 55 | `valid_text` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 60 | `positive_timestamp` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 64 | `valid_commit` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 78 | `exact_fields` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 85 | `dense_array` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 102 | `valid_id_list` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 117 | `normalize_family` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 174 | `normalize_writer` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 206 | `Manifest.validate` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |
| 320 | `Manifest.verify_for_activation` | compatibility wrapper | Application inventory manifest is not a core DataStore session primitive; move to application-owned RTBF tooling if deployed. |

<caption> 341 lines; 13073 UTF-8 characters; 10 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreMailboxV2Migration.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 42 | `finite` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 46 | `valid_text` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 50 | `now_default` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 54 | `copy_checkpoint` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 69 | `validate_checkpoint` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 99 | `same_checkpoint` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 113 | `dense_page` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 124 | `deep_equal` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 138 | `legacy_fields` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 158 | `adapter_call` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 164 | `Runner.new` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 205 | `load` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 217 | `verify_frozen` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 229 | `persist` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 239 | `advance` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 257 | `ensure_checkpoint` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 286 | `verify_import` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 315 | `step_page` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 375 | `self:Step` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 410 | `self:Activate` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |
| 451 | `self:GetStatus` | delete | Legacy mailbox V3-to-V2 migration coordinator; explicit associated migration removal target. |

<caption> 461 lines; 20990 UTF-8 characters; 21 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreMailboxV2MigrationAdapter.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 27 | `fail_result` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 31 | `Adapter.bind` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 51 | `args` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 55 | `source_page` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 65 | `freeze_legacy` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 73 | `verify_source_frozen` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 91 | `verify_complete` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 111 | `read_active_page` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 114 | `read_dead_letter_page` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |

<caption> 125 lines; 5891 UTF-8 characters; 9 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreMaintenanceAtomicTombstone.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 37 | `normalized_scope` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 41 | `valid_text` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 48 | `generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 56 | `clone` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 70 | `invoke_pure` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 88 | `default_get_options` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 95 | `callback_boolean` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 108 | `AtomicTombstone.new` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 138 | `get_options` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 143 | `read_fresh` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 151 | `matches_tombstone` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 158 | `classify_readback` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 193 | `classify_fence_readback` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 232 | `self:FenceIfGeneration` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 312 | `release_fence_if_generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 343 | `self:FenceAndDeleteIfGeneration` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 408 | `self:DeleteIfGeneration` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |

<caption> 499 lines; 21531 UTF-8 characters; 17 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreMaintenanceDataStoreAdapter.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 81 | `valid_text` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 85 | `nonnegative_integer` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 92 | `copy_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 104 | `inspection_failure` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 114 | `valid_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 144 | `same_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 155 | `normalized_scope` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 159 | `same_store` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 163 | `prefixes_overlap` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 170 | `Adapter.new` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 219 | `instance_factory` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 274 | `get_store` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 285 | `get_options` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 291 | `read_fresh` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 301 | `parse_cursor` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 323 | `make_cursor` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 333 | `adapter:NextPage` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 388 | `adapter:Inspect` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 445 | `adapter:DeleteIfGeneration` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 517 | `adapter:LoadCheckpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 527 | `adapter:PersistCheckpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 566 | `adapter:NewRunner` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 571 | `next_page` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 574 | `inspect` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 577 | `delete_if_generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 580 | `load_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 583 | `persist_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |

<caption> 597 lines; 22603 UTF-8 characters; 27 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreMaintenanceManifestBinding.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 88 | `exact_fields` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 95 | `text` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 102 | `generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 107 | `timestamp` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 111 | `valid_commit` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 125 | `dense_array` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 145 | `freeze_family` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 192 | `validate_manifest` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 275 | `clone` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 288 | `invoke_non_yielding` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 306 | `policy_boolean` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 321 | `Binder.bind` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 377 | `read_generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 382 | `inspect` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 422 | `can_delete` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 436 | `make_tombstone` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 457 | `is_tombstone` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 479 | `is_eligible` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 494 | `dependencies_clear` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 510 | `make_tombstone` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 537 | `is_tombstone` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 549 | `delete_if_generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 562 | `get_generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |

<caption> 595 lines; 22944 UTF-8 characters; 23 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreMaintenanceRobloxAdapter.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 45 | `valid_text` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 49 | `nonnegative_integer` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 54 | `copy_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 62 | `same_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 74 | `validate_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 90 | `make_get_options` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 97 | `Adapter.new` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 134 | `create_options` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 136 | `load_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 147 | `persist_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 176 | `next_page` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 215 | `inspect` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 258 | `delete_if_generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |

<caption> 297 lines; 12988 UTF-8 characters; 13 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreMaintenanceRunner.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 9 | `call` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 15 | `valid_text` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 19 | `valid_integer` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 32 | `validate_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 48 | `same_checkpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 59 | `Runner.new` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 94 | `guard` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 110 | `delete_if_generation` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 126 | `persist_progress` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 164 | `runner:Step` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 195 | `runner:Run` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 239 | `runner:Stats` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |
| 248 | `runner:GetCheckpoint` | delete | Maintenance and migration adapters are application-owned operational workflows, not required by the two-module persistence core. Move to an app-specific package only where the consuming application has accepted inventories, authorization, and live-service tests. |

<caption> 255 lines; 10559 UTF-8 characters; 13 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreOutboxConsumerAdapter.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 94 | `valid_text` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 98 | `positive_integer` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 103 | `positive_version` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 108 | `emit` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 123 | `normalize_config` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 168 | `validate_record` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 190 | `validate_envelope` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 249 | `OutboxConsumerAdapter.new` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 254 | `resolve_mailbox` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 270 | `mailbox_guard` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 293 | `process_event` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 345 | `reducer` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 395 | `GetMailbox` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 398 | `ProcessNextAsync` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 424 | `ProcessBatchAsync` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 457 | `PruneInboxReceiptsAsync` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 488 | `Invalidate` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |

<caption> 498 lines; 21343 UTF-8 characters; 17 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreOutboxMailboxAdapter.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 41 | `normalize_config` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 64 | `emit` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 74 | `positive_integer` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 79 | `validate_destination` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 105 | `validate_event` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 127 | `deeply_equal` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 144 | `OutboxMailboxAdapter.new` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 148 | `resolve_mailbox` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 164 | `mailbox_guard` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 190 | `dispatch` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |
| 275 | `GetMailbox` | delete | Transactional outbox-to-mailbox delivery adapter; explicit removal target. |

<caption> 283 lines; 13058 UTF-8 characters; 11 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreServices.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 27 | `Services.new` | delete | The service aggregator directly requires all optional adapters and contradicts the two-module packaging contract. |

<caption> 116 lines; 5306 UTF-8 characters; 1 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreV2.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 16 | `finite` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 20 | `valid_text` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 24 | `is_reserved_data_key` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 28 | `copy` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 41 | `canonical` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 87 | `digest` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 97 | `pure` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 111 | `io_call` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 119 | `key_count` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 125 | `text_error` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 129 | `normalize_result` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 140 | `adapter_call` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 152 | `record_data` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 159 | `record_stats` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 165 | `request_material` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 172 | `transaction_run` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 183 | `transform` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 207 | `dense_array` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 217 | `normalize_message` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 232 | `new_inbox` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 234 | `service.ApplyBatch` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 292 | `service.ApplyAsync` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 297 | `service.PruneReceipts` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 319 | `new_outbox` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 321 | `service.DispatchBatches` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 337 | `service.PruneBatches` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 350 | `service.PruneTransactionReceiptsBatches` | delete | Inbox, outbox and user-facing idempotent business transaction services; explicit removal target. Core persistence write reconciliation remains in RecordStore. |
| 368 | `new_governor` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 371 | `now_ms` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 388 | `policy_valid` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 422 | `governor:SetPolicy` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 441 | `governor:Observe` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 462 | `governor:Admit` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 501 | `governor:Release` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 514 | `governor:AcquireRetryToken` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 524 | `governor:ChooseBatchSize` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 531 | `governor:ScheduleDue` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 536 | `governor:PopDue` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 549 | `governor:Enqueue` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 573 | `choose_index` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 619 | `governor:SelectCandidates` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 693 | `governor:MarkSelected` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 705 | `governor:TakeNext` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 720 | `governor:MarkCompleted` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 725 | `governor:ShadowNext` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 730 | `governor:Replay` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 740 | `governor:GetDurabilitySLO` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 765 | `governor:GetContentionDiagnostics` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 769 | `governor:Stats` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 779 | `shared_runtime_governor` | simplify | Second scheduler/governor implementation. Remove duplication; retain only compatibility forwarding to the single RecordStore scheduler if the API audit requires it. |
| 788 | `path_diff` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 793 | `add` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 804 | `walk` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 830 | `trace_event_identity` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 837 | `trace_event_less` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 844 | `new_tracer` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 852 | `event_id_generator` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 861 | `next_trace_event_id` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 869 | `for_each_event` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 879 | `tracer:Emit` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 920 | `tracer:GetOperationTrace` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 969 | `tracer:FlushAsync` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 1007 | `tracer:GetOperationTraceAsync` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 1031 | `add_event` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 1078 | `tracer:Drain` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 1092 | `tracer:Stats` | retain | Bounded trace/diagnostic services; keep only if the final public API explicitly includes them, otherwise move to optional external tooling. |
| 1103 | `new_migrations` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1108 | `manifest_key` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1111 | `same_manifest` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1116 | `apply_manifest_patch` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1127 | `manifest_matches_patch` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1144 | `save_manifest` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1181 | `registry:Register` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1206 | `registry:Plan` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1223 | `registry:Preview` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1242 | `registry:MigrateAsync` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1307 | `registry:GetStatus` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1316 | `registry:ResolveQuarantine` | retain | Schema migration registry and preview. This is distinct from legacy mailbox migration; preserve only if its public API/value is confirmed. |
| 1341 | `new_doctor` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1343 | `doctor.Inspect` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1349 | `visit` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1368 | `doctor.Diff` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1369 | `doctor.DiffVersionsAsync` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1375 | `doctor.PreviewRepair` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1392 | `doctor.Restore` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1467 | `quarantine_manifest_key` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1471 | `resolve_quarantine_identity` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1494 | `is_record_subject` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1501 | `read_quarantine_manifest` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1514 | `durable_quarantine_fence` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1528 | `manifest_from_fence` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1556 | `doctor.QuarantineAsync` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1821 | `doctor.GetQuarantineStatusAsync` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1890 | `doctor.CheckWritableAsync` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 1912 | `doctor.ResolveQuarantineAsync` | compatibility wrapper | Profile diagnosis, repair, and quarantine are operational app services. Keep an app-owned extension only if there is an accepted caller and authorization/fencing contract. |
| 2139 | `saga_coordinator` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2144 | `valid_saga_leg_outcomes` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2159 | `valid_transition_history` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2184 | `valid_saga_record_shape` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2214 | `read_saga_record` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2218 | `update_saga` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2284 | `api:GetStatus` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2297 | `api:RequireManualResolutionAsync` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2356 | `api:ResolveManualAsync` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2487 | `api:TransferAsync` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2501 | `mark` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2507 | `run_leg` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2563 | `refund_source` | delete | Cross-profile saga/transfer and manual-resolution workflows are application business orchestration, not core profile persistence. |
| 2718 | `new_receipt_processor` | delete | Developer product receipt processing is an application purchase integration. |
| 2725 | `api:GetStatusAsync` | delete | Developer product receipt processing is an application purchase integration. |
| 2733 | `api:CreateHandler` | delete | Developer product receipt processing is an application purchase integration. |
| 2775 | `api:BindLegacyProcessReceipt` | delete | Developer product receipt processing is an application purchase integration. |
| 2782 | `render_template` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 2790 | `matches_erasure_template` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 2802 | `new_erasure` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 2875 | `valid_user_id` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 2879 | `manifest_key` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 2880 | `coordinator:RenderTemplates` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 2887 | `validate_plan_manifest` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 2979 | `coordinator:PlanAsync` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 3097 | `coordinator:ExecuteAsync` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 3132 | `family_inventory_items` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 3263 | `coordinator:GetStatus` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 3281 | `coordinator:IsErased` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 3309 | `coordinator:ShouldBlockWrites` | delete | User-data erasure orchestration requires application-owned inventories/writer fences/authorization; not core startup. |
| 3359 | `new_projections` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3362 | `key_for` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3363 | `service:Register` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3369 | `projection_event_receipt_status` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3380 | `valid_projection_receipts` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3396 | `service:ApplyAsync` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3467 | `service:GetAsync` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3474 | `service:RebuildAsync` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3491 | `same_canonical` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3497 | `rebuild_key` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3500 | `service:GetRebuildStatusAsync` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3516 | `service:RebuildDurableAsync` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3523 | `matches` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3557 | `result` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3572 | `replace_manifest` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3585 | `stop_with_status` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3648 | `service:ReserveUnique` | delete | Projection, rebuild and unique-reservation services are optional application data workflows, not required for the two-module profile API. |
| 3671 | `new_read_coalescer` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3686 | `make_cache_key` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3690 | `heap_less` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3695 | `heap_swap` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3704 | `heap_sift_up` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3713 | `heap_sift_down` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3728 | `heap_push` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3735 | `heap_remove` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3753 | `remove_cache_entry` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3761 | `service:GetAsync` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3832 | `service:Invalidate` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3845 | `service:Clear` | simplify | Read coalescer: fold into the core only if measurements show a real profile-read bottleneck and semantics can be preserved. |
| 3854 | `service:Stats` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3866 | `canonical_request` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3871 | `new_maintenance` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3873 | `service.AssessPayload` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3879 | `service.SelectEncoding` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3895 | `service.DecodeEncoding` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3903 | `service.ShouldSave` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3909 | `service.NewCompactor` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3917 | `compactor:RunStep` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 3934 | `checkpoint` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 4042 | `compactor:Resume` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 4043 | `compactor:Pause` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 4044 | `compactor:Stats` | delete | Optional V2 maintenance/compaction services are outside the core API unless a supported caller is identified. |
| 4050 | `V2.new` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4074 | `Fingerprint` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4079 | `new` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4086 | `merged_options.encode` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4091 | `merged_options.activation_guard` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4095 | `merged_options.activation_guard` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4109 | `get_shared` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4121 | `api.Transactions.Run` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4122 | `api.Transactions.CommitWithOutbox` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4123 | `api.Transactions.RetryAdvice` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4134 | `api.ApplyRuntimePolicy` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4169 | `api.ApplySchedulerPolicy` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4177 | `api.GetRuntimeSnapshot` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4202 | `api.GetDurabilitySLO` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4205 | `api.GetContentionDiagnostics` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4208 | `api.ShouldSave` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4211 | `api.BindMailboxWakeups` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |
| 4235 | `V2.fingerprint` | delete | The separate V2 service façade and its exported service bundle are incompatible with the exact two-ModuleScript contract; any surviving capability must be internalized deliberately or externalized. |

<caption> 4237 lines; 216761 UTF-8 characters; 185 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/RecordStoreV2Acceleration.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| 27 | `finite` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 31 | `valid_text` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 35 | `has_method` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 40 | `canonical` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 88 | `owner_material` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 103 | `owner_hash` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 114 | `shard_for` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 119 | `disconnect` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 124 | `Acceleration.new` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 171 | `schedule` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 227 | `topic_for` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 231 | `remove_pending` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 261 | `seen_heap_less` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 266 | `seen_heap_swap` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 275 | `seen_heap_sift_up` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 284 | `seen_heap_sift_down` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 299 | `seen_heap_push` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 306 | `seen_heap_remove` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 326 | `remove_seen` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 350 | `remember_event` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 391 | `schedule_callback` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 401 | `queue_owner` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 445 | `self:_receive` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 471 | `self:_pump` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 494 | `self:Register` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 510 | `handle:Disconnect` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 524 | `self:Publish` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 565 | `self:PollMemoryHints` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 604 | `self:_schedule_memory_poll` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 615 | `self:Start` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 643 | `self:Stop` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |
| 656 | `self:Stats` | delete | Mailbox wake-up acceleration adapter and MemoryStore hints are explicit removal targets; the new session transport is designed separately. |

<caption> 670 lines; 24392 UTF-8 characters; 32 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>

### `src/PlayerDataInitializer/init.server.luau`

| Line | Function | Preliminary disposition | Work / rationale |
|---:|---|---|---|
| - | No named function declarations | delete | Remove the installer script from the package and put runtime startup under application control. |

<caption> 12 lines; 257 UTF-8 characters; 0 line-anchored named declaration/function-assignment candidates; token-aware keyword and function-expression counts are recorded in the companion closure inventory. </caption>


## Supplement: current public surface and installed module graph

This supplement records the externally visible API surface separately from the first-pass named function table. The anonymous factory assignments below are public exports even though a line-anchored function-declaration scan cannot attribute their bodies to a named declaration.

### Current installed tree

The default Rojo project maps:

- `src/PlayerDataInitializer` under `ServerScriptService.PlayerDataInitializer`.
- `src/CodeNum` under `ReplicatedStorage.CodeNum`.

The current source tree contains 29 ModuleScripts plus the `init.server.luau` Script. There is no `RSConfig.luau`. The default installed tree therefore does not meet the two-module target. Current tests and examples use alternate Rojo project files, so their trees must be checked independently from the default installation tree.

### Core RecordStore public entry points and exported types

The current `RecordStore` module exposes these categories:

| Surface | Exported names / members |
|---|---|
| Construction | `RecordStore.new`, `RecordStore.Mock` |
| Lifecycle | `RecordStore.shutdown`, `RecordStore.is_shutting_down`, `RecordStore.get_server_id` |
| Profile inspection | `read_async`, `get_session_status_async`, `inspect_profile_async`, `diff_profile_versions_async`, `list_versions_async`, `get_version_async`, `get_version_at_time_async` |
| Schema migration | `register_migration`, `preview_migration_async` |
| Quarantine | `get_quarantine_fence_status_async`, `quarantine_profile_writes_async`, `mark_quarantine_release_pending_async`, `release_quarantine_fence_async` |
| Erasure | `get_erasure_status_async`, `erase_user_data_async`, `purge_erased_versions_async` |
| Scheduler administration | `configure_scheduler_policy`, `configure_scheduler_rollout`, `set_scheduler_enabled`, `schedule_work`, `get_scheduler_snapshot`, `compare_scheduler_shadow`, `replay_scheduler_trace` |
| Diagnostics | `get_health_snapshot`, `is_retryable_result`, `get_diagnostic_code` |
| Durable queue | `enqueue_async` |
| Mailbox migration | `begin_mailbox_v2_migration_async`, `get_mailbox_v2_migration_status_async`, `get_mailbox_v2_migration_source_page_async` |
| Utility and optional services | `SHA256`, `DurableStreams`, `DurableStreamPublisher`, `DurableStreamWorker`, `TransientMessaging`, `MailboxV2` |

The `Record` exported type declares the instance contract, including read accessors, data/metadata mutation, observers, user IDs, save, lifecycle, diagnostics, queue and mailbox methods, and the generic transaction/inbox/outbox methods. The complete signatures are in the `Record` type block in `RecordStore.luau`; they must be copied into the Task 2 API matrix before the redesign chooses which signatures survive. The current module also exports 48 Luau types, including `Record`, `Options`, `JsonValue`, `ResultCode`, `SessionState`, `Snapshot`, `DurableSnapshot`, diagnostic and migration types, queue/message types, transaction and outbox types, and erasure/quarantine types.

The embedded `MailboxV2`, durable stream `Stream`, stream publisher/worker and transient messaging `Client` have their own method surfaces. They are not all members of the profile `Record` object, but are reachable through module exports. Task 2 must inventory and decide every reachable name, not only `Record` instance methods.

### Direct dependency graph observed at module boundaries

The current implementation intentionally puts the core in one large file, with optional application services layered outside it. The following static edges were observed in module headers and service constructors:

| Consumer | Direct dependency |
|---|---|
| `PlayerData` | `PlayerDataCore` |
| `PlayerDataCore` | `RecordStore`, `IntegerInfinityValue`; lazy application factory requires for `CodeNumValue` and number formatting |
| `PlayerDataErasure` | `RecordStore`, `RecordStoreV2` |
| `PlayerDataErasureManifestBinding` | `RecordStore` |
| `PurchaseAuthorityMigrationRunner` | `RecordStore` SHA-256 export |
| `PurchaseDataStoreAuthority` | `RecordStore` SHA-256 export |
| `PurchaseEntitlementDataStoreAuthority` | `RecordStore` SHA-256 export |
| `PurchaseReceiptProcessor` | `RecordStore` |
| `RecordStoreMaintenanceManifestBinding` | `RecordStoreMaintenanceAtomicTombstone` |
| `RecordStoreOutboxConsumerAdapter` | `RecordStore`, `RecordStoreV2` |
| `RecordStoreOutboxMailboxAdapter` | `RecordStore` |
| `RecordStoreServices` | `RecordStoreV2`, acceleration, mailbox migration and adapter, purchase and entitlement modules, maintenance modules, application inventory, erasure modules, and outbox adapters |
| `init.server.luau` | Child Script `PlayerData` |

`RecordStoreV2`, `RecordStoreV2Acceleration`, most maintenance adapters, CodeNum and the CodeNumValue codec do not show a direct ModuleScript require in their module headers; dependencies are injected or provided by callers. This is relevant to the consolidation: removing a file from the default Rojo tree is not sufficient while an external app script, service aggregator, or optional adapter can still require it.

This is a boundary-level graph, not yet a complete transitive require graph. The follow-up must scan all require expressions, including lazy and conditional ones, across complete source files and all application repositories that consume this package.

### Task 1 completion gaps

The current inventory is substantial but still a first-pass audit, not the Task 1 acceptance proof:

- The 1,527 line-anchored named-declaration/function-assignment candidates are enumerated and given provisional dispositions. Anonymous function expressions and factory-return closures are counted only indirectly, not individually inventoried.
- Exported type names and major public API categories are listed, but every exported type member and every nested `MailboxV2`/Streams/Mock method has not yet been expanded into the public API matrix.
- Internal direct-require edges have been sampled at module boundaries, but a full AST/parser-backed transitive require graph has not yet been generated.
- External consumer call sites outside this repository have not been searched; they cannot be inferred from this repository alone.
- Tests and benchmark runners have been counted and selected CI steps have been recorded, but every test has not yet been mapped to its exact invariant and failure mode.
- The persisted-format map records all key families identified so far, but leaves explicit follow-up work for the Durable Streams manifest, configured maintenance stores, and application-specific external stores.

Do not mark Task 1 complete until these gaps are resolved or explicitly scoped as external deployment evidence that the consuming game owner must provide. This avoids treating a useful first inventory as proof that no compatibility dependency remains.


## Branch addition: RSConfig

The branch adds `src/PlayerDataInitializer/RSConfig.luau` after the original 30-file main snapshot used by the tables above. It is 31 lines, starts with `--!strict`, returns one declarative table, and contains no function declarations or function-valued expressions. It is installed as the second public ModuleScript alongside `RecordStore.luau`. The inventory's historical 30-file function totals remain anchored to the original base commit; current branch inventory is therefore 31 source Luau files, with RSConfig contributing zero functions.
