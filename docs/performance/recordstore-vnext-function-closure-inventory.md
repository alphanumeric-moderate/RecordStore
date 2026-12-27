# RecordStore source function and closure inventory

## Snapshot and counting method

- Repository: `alphanumeric-moderate/RecordStore`
- Source baseline: `main` at `f9d7295095c4ea63d695524c8526fb798ba54f50`; token-aware scan covers the 30 original `src/` Luau files on that baseline. The redesign branch adds `RSConfig.luau`, which is separately recorded below.
- Files scanned: 30 Luau files below `src/`.
- Scanner: token-aware lexical pass over source blobs. It ignores line comments, long comments, quoted strings, and long-bracket strings, and identifies executable `function` keywords and their source lines. Named declarations are recognized from a function name followed by optional generic parameters and an argument list. Other executable function expressions are classified separately.
- This is **not an AST or full Luau parser**. The scanner does not resolve scopes or bind a function expression to its assigned variable, and it does not parse code interpolations inside backtick strings. It is more complete than a line-anchored regex, but the final audit must use parser/AST support if function binding, parent/child scope, or body-level control-flow evidence is required.

## Aggregate

| Measure | Count |
|---|---:|
| Source Luau files | 30 |
| Source lines | 47,674 |
| Executable `function` keywords | 2,008 |
| Named function declarations | 1,376 |
| Anonymous / function-valued expressions | 632 |

The count of expressions is based on lexical function syntax. The core file's expression locations were re-scanned independently after detecting a two-entry omission in the initial inventory table. It includes callbacks, inline handlers, and functions assigned through function expressions. It should not be interpreted as 632 unique runtime closure allocations: Luau may cache eligible closures, and the source-level expression count is not an allocation count.

## Per-file inventory

The final column lists the starting source lines of every function expression that the scanner did not identify as a named function declaration. Those expressions include callbacks and named values assigned with `=`, so the label is deliberately syntax-based rather than a claim that every entry is an unbound closure.

| Source file | Lines | Function keywords | Named declarations | Function expressions | Expression start lines |
|---|---:|---:|---:|---:|---|
| `src/CodeNum/init.luau` | 3,827 | 140 | 139 | 1 | 1761 |
| `src/PlayerDataInitializer/CodeNumFormatter.luau` | 219 | 9 | 9 | 0 | — |
| `src/PlayerDataInitializer/CodeNumValue.luau` | 850 | 52 | 34 | 18 | 167, 186, 231, 255, 298, 324, 371, 392, 398, 421, 484, 495, 525, 570, 605, 631, 640, 698 |
| `src/PlayerDataInitializer/IntegerInfinityValue.luau` | 125 | 7 | 4 | 3 | 90, 105, 115 |
| `src/PlayerDataInitializer/PlayerData.luau` | 6 | 0 | 0 | 0 | — |
| `src/PlayerDataInitializer/PlayerDataCore.luau` | 2,609 | 124 | 59 | 65 | 69, 72, 75, 78, 83, 86, 89, 93, 504, 674, 721, 747, 826, 832, 839, 865, 873, 880, 900, 1013, 1027, 1041, 1060, 1061, 1113, 1119, 1128, 1207, 1297, 1403, 1404, 1409, 1458, 1465, 1644, 1683, 1692, 1785, 1803, 1871, 1971, 1990, 2024, 2034, 2073, 2091, 2157, 2172, 2190, 2193, 2196, 2200, 2237, 2299, 2337, 2338, 2398, 2495, 2500, 2574, 2577, 2580, 2583, 2586, 2595 |
| `src/PlayerDataInitializer/PlayerDataErasure.luau` | 299 | 11 | 7 | 4 | 133, 166, 195, 226 |
| `src/PlayerDataInitializer/PlayerDataErasureManifestBinding.luau` | 297 | 8 | 7 | 1 | 253 |
| `src/PlayerDataInitializer/PurchaseAuthorityMigrationRunner.luau` | 753 | 23 | 18 | 5 | 372, 404, 405, 538, 640 |
| `src/PlayerDataInitializer/PurchaseDataStoreAuthority.luau` | 624 | 42 | 21 | 21 | 257, 284, 285, 293, 294, 295, 358, 382, 396, 413, 418, 430, 438, 459, 464, 488, 507, 508, 536, 600, 608 |
| `src/PlayerDataInitializer/PurchaseEntitlementDataStoreAuthority.luau` | 705 | 40 | 33 | 7 | 253, 260, 345, 356, 366, 485, 643 |
| `src/PlayerDataInitializer/PurchaseEntitlementReceiptCoordinator.luau` | 416 | 19 | 18 | 1 | 98 |
| `src/PlayerDataInitializer/PurchaseEntitlementReceiptHandler.luau` | 66 | 5 | 2 | 3 | 31, 34, 48 |
| `src/PlayerDataInitializer/PurchaseInventoryManifest.luau` | 434 | 12 | 11 | 1 | 316 |
| `src/PlayerDataInitializer/PurchaseReceiptProcessor.luau` | 1,035 | 32 | 19 | 13 | 287, 335, 422, 441, 512, 600, 690, 781, 836, 859, 1021, 1025, 1028 |
| `src/PlayerDataInitializer/RecordStore.luau` | 26,437 | 998 | 658 | 340 | 943, 1246, 1281, 2036, 2404, 2784, 2854, 3127, 3165, 3168, 3501, 3644, 3838, 3884, 3908, 3918, 3932, 3942, 3943, 4031, 4069, 4107, 4163, 4277, 4305, 4308, 4371, 4444, 4531, 4605, 4770, 4849, 4905, 4999, 5120, 5315, 5381, 5425, 5468, 5472, 5476, 5500, 5866, 6030, 6044, 6094, 6106, 6147, 6264, 6328, 6354, 6428, 6486, 6489, 6532, 6533, 6536, 6663, 6710, 6762, 6792, 6837, 6862, 6980, 6992, 7004, 8106, 8134, 8160, 8173, 8204, 8286, 8393, 8430, 8563, 8805, 8926, 8975, 9076, 9083, 9110, 9120, 9141, 9293, 9320, 9365, 9526, 9558, 9698, 9842, 9843, 10127, 10764, 10832, 11058, 11176, 11184, 11192, 11234, 11348, 11403, 11433, 11529, 11611, 11673, 11754, 11764, 11773, 11785, 11807, 11820, 11826, 11974, 11975, 11992, 11993, 12152, 12436, 12464, 12535, 12607, 13026, 13131, 13195, 13353, 13804, 13825, 13902, 13956, 14083, 14196, 14388, 14475, 14498, 14702, 14729, 14821, 14837, 14875, 14903, 14921, 14949, 14952, 14991, 14992, 15041, 15070, 15137, 15157, 15160, 15233, 15234, 15349, 15444, 15547, 15662, 15795, 15811, 15986, 16042, 16462, 16752, 17057, 17262, 17386, 17412, 17491, 17647, 17651, 17854, 17859, 17862, 17867, 17872, 17877, 17882, 17909, 17911, 17913, 17915, 17918, 17919, 17922, 17932, 17985, 18014, 18037, 18038, 18039, 18069, 18172, 18220, 18221, 18237, 18256, 18298, 18314, 18343, 18382, 18404, 18413, 18420, 18427, 18435, 18441, 18452, 18463, 18469, 18479, 18494, 18508, 18519, 18532, 18553, 18573, 18592, 18600, 18603, 18610, 18878, 18980, 19010, 19047, 19086, 19250, 19409, 19542, 19833, 19933, 20024, 20119, 20305, 20316, 20375, 20457, 20459, 20469, 20471, 20481, 20592, 20723, 20810, 20864, 20867, 20877, 20880, 20892, 20999, 21163, 21201, 21315, 21317, 21322, 21325, 21336, 21552, 21563, 21599, 21662, 21665, 21671, 21673, 21678, 21684, 21690, 21712, 21841, 21877, 22091, 22100, 22110, 22112, 22121, 22123, 22134, 22136, 22159, 22165, 22168, 22181, 22231, 22349, 22407, 22429, 22432, 22448, 22751, 23062, 23072, 23082, 23300, 23361, 23426, 23501, 23573, 23607, 23907, 24397, 24440, 24509, 24558, 24606, 24648, 24843, 25013, 25024, 25115, 25172, 25382, 25429, 25542, 25570, 25573, 25577, 25657, 25660, 25752, 25808, 25884, 25887, 25891, 25933, 25936, 25939, 25953, 26047, 26050, 26053, 26059, 26139, 26173, 26213, 26230, 26304, 26312, 26325, 26364, 26374, 26391, 26402 |
| `src/PlayerDataInitializer/RecordStoreApplicationInventory.luau` | 340 | 10 | 10 | 0 | — |
| `src/PlayerDataInitializer/RecordStoreMailboxV2Migration.luau` | 460 | 23 | 21 | 2 | 382, 413 |
| `src/PlayerDataInitializer/RecordStoreMailboxV2MigrationAdapter.luau` | 124 | 9 | 7 | 2 | 111, 114 |
| `src/PlayerDataInitializer/RecordStoreMaintenanceAtomicTombstone.luau` | 498 | 25 | 16 | 9 | 73, 138, 144, 255, 256, 318, 319, 436, 437 |
| `src/PlayerDataInitializer/RecordStoreMaintenanceDataStoreAdapter.luau` | 596 | 39 | 21 | 18 | 219, 292, 339, 346, 353, 407, 462, 489, 490, 518, 532, 536, 537, 571, 574, 577, 580, 583 |
| `src/PlayerDataInitializer/RecordStoreMaintenanceManifestBinding.luau` | 594 | 25 | 18 | 7 | 291, 474, 479, 494, 510, 537, 562 |
| `src/PlayerDataInitializer/RecordStoreMaintenanceRobloxAdapter.luau` | 296 | 18 | 12 | 6 | 134, 137, 154, 155, 197, 245 |
| `src/PlayerDataInitializer/RecordStoreMaintenanceRunner.luau` | 254 | 14 | 11 | 3 | 110, 126, 180 |
| `src/PlayerDataInitializer/RecordStoreOutboxConsumerAdapter.luau` | 497 | 23 | 12 | 11 | 175, 277, 279, 395, 398, 403, 404, 424, 457, 472, 488 |
| `src/PlayerDataInitializer/RecordStoreOutboxMailboxAdapter.luau` | 282 | 16 | 10 | 6 | 55, 80, 175, 224, 243, 275 |
| `src/PlayerDataInitializer/RecordStoreServices.luau` | 115 | 1 | 1 | 0 | — |
| `src/PlayerDataInitializer/RecordStoreV2.luau` | 4,236 | 236 | 167 | 69 | 101, 143, 154, 161, 253, 301, 540, 674, 850, 852, 928, 974, 984, 1151, 1253, 1269, 1323, 1448, 1475, 1518, 1570, 1636, 1736, 1790, 1924, 1970, 2033, 2069, 2092, 2115, 2222, 2321, 2425, 2494, 2502, 2531, 2565, 2601, 2636, 2691, 2734, 2752, 2776, 3066, 3189, 3203, 3241, 3420, 3537, 3573, 3653, 4074, 4079, 4086, 4091, 4095, 4109, 4121, 4122, 4123, 4134, 4169, 4177, 4202, 4205, 4208, 4211, 4224, 4235 |
| `src/PlayerDataInitializer/RecordStoreV2Acceleration.luau` | 669 | 46 | 31 | 15 | 36, 121, 153, 161, 171, 186, 196, 433, 487, 550, 556, 575, 607, 624, 625 |
| `src/PlayerDataInitializer/init.server.luau` | 11 | 1 | 0 | 1 | 9 |

## Audit implications

1. The original `recordstore-vnext-function-inventory.md` remains the named-declaration index with preliminary disposition and rationale. Its 1,527 rows came from a line-anchored declaration/function-assignment scan; that count is a different classification from this lexical pass.
2. The new scan identifies 632 function expressions that require call-site review. An expression may be a callback, local function-valued binding, public function assignment, test hook, or factory closure; its line alone is not enough to decide whether it should be rewritten or removed.
3. Function expression body audit must trace the enclosing operation, yield behavior, mutation, error boundary, capture lifetime, caller frequency, and callback replay/side-effect semantics.
4. For every `UpdateAsync` transform, audit the entire transitive call graph for yielding, external side effects, process-local mutation, and nondeterminism.
5. Do not equate the number of source function expressions with runtime closure allocations or performance impact.
6. The current source-analysis CI passed on the updated typecheck DataModel map. That establishes analyzer acceptance in the configured environment, not full semantic coverage.

## Remaining parser-backed work

- Use a Luau parser/AST tool that can report all function declaration and expression nodes with spans and enclosing scopes; compare its count against this lexical inventory.
- Associate each function expression with its enclosing statement/field/argument and capture set.
- Generate call edges where static resolution is possible; annotate dynamic callbacks, event registrations, injected handlers and service adapters manually.
- Complete body-level disposition and evidence for the named declarations already indexed.
- Profile only the functions on a demonstrated hot path. Do not treat source count or nested function depth as an optimization target by itself.


## Current redesign-branch addition

The branch adds `src/PlayerDataInitializer/RSConfig.luau` (29 newline-terminated source lines). It begins with `--!strict`, contains a declarative return table, and has zero `function` keywords or function-valued expressions. Current branch source count is therefore 31 Luau files (30-file base snapshot + RSConfig); the aggregate above remains tied to the base snapshot so comparisons against main are reproducible.


## Current redesign-branch lexical delta

The current branch adds two anonymous function expressions and one named local declaration to `RecordStore.luau` relative to the original main source snapshot:

- `freeze_config_default_data`: one named local declaration.
- The internal cache factory and the returned `prepare_config_arguments` function: two function-valued expressions. The preparation function is anonymous in syntax because it is returned from the immediately invoked factory; do not count it as a named declaration.
- `RSConfig.luau`: 29 newline-terminated lines and no function keywords.

| Current branch measure | Count |
|---|---:|
| Source Luau files | 31 |
| Source line count | 47,889 |
| Current `RecordStore.luau` newline-terminated lines | 26,623 |
| Current `RecordStore.luau` executable function keywords | 1,001 |
| Current `RecordStore.luau` named declarations | 659 |
| Current `RecordStore.luau` function-valued expressions | 342 |
| All-source executable function keywords | 2,011 |
| All-source named declarations | 1,377 |
| All-source function-valued expressions | 634 |

The branch totals are the main-baseline 30-file totals plus 186 newline-terminated lines, one named declaration and two function-valued expressions in `RecordStore.luau`, plus the 29-line, zero-function `RSConfig.luau` module. They remain lexical counts, not AST or runtime-allocation counts.

The cache/factory lives inside the temporary `RecordStore._internals.prepare_config_arguments` closure and is captured by the production and Mock constructor IIFEs before `_internals` is removed from the public module. This placement is deliberate: adding more top-level locals to the consolidated core exceeded Luau's 200-local register limit in the regression compiler. The current branch's Reconcile optimization does not add or remove function expressions. The full regression workflow passed on implementation/test head `1be6677845019a7f0c37db2cc0ac4fc70cdabc2d`, including the strict RSConfig and Reconcile tests. The strict typecheck for that head and a fresh run for the current documentation-updated PR head remain pending. This source-level scan remains non-AST.
