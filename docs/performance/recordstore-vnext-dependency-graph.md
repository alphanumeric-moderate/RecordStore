# RecordStore vNext repository-local dependency graph

## Snapshot and method

- Repository: `alphanumeric-moderate/RecordStore`
- Reviewed implementation source snapshot: `58d809cd2b7371e000df1680ea5e375a461078d6`; the current core and RSConfig blob identities below are unchanged from that source commit.
- `RecordStore.luau` blob: `62db29d8868e2e2258286b34f4f0ba66902bfb50`; `RSConfig.luau` blob: `7e4254b66fdd61d3455147fef05816dbb328df13`.
- The initial 38-edge scan missed one direct child-ModuleScript require in `init.server.luau`; this correction brings the source graph to 39 edges.
- Scope: all 31 `.luau` files under `src/` (the original 30-file baseline plus `RSConfig.luau`).
- Method: each source blob was inspected for literal `require(...)` expressions, including `script.Parent.Module` and `script.Parent:WaitForChild("Module")` forms. The scanner records file/line/argument, then resolves the direct parent-child module name against the source tree. Dependency injection and non-require child references are recorded separately.
- Result: 39 statically resolved ModuleScript require edges across 14 requiring source modules; 17 source files have no direct ModuleScript require edge. This includes lazy `require` calls inside `CodeNumValue` and `PlayerDataCore`.

This is the repository-local dependency graph. It does not include dependencies loaded through external game scripts, string-based dynamic asset loading, packages installed only in consuming games, or modules outside this repository.

## Static require edges

| Consumer | Line | Direct target | Dependency kind |
|---|---:|---|---|
| `init.server.luau` | 4 | `PlayerData` | Eager direct require of child ModuleScript |
| `PlayerData.luau` | 4 | `PlayerDataCore` | Eager direct require |
| `PlayerDataCore.luau` | 6 | `RecordStore` | Eager direct require |
| `PlayerDataCore.luau` | 7 | `IntegerInfinityValue` | Eager direct require |
| `PlayerDataCore.luau` | 63 | `CodeNumValue` | Lazy require in the CodeNumValue factory loader |
| `PlayerDataCore.luau` | 113 | `CodeNumFormatter` | Lazy require in the formatter loader |
| `CodeNumValue.luau` | 104 | `CodeNumFormatter` | Lazy require in `resolve_formatter` |
| `PlayerDataErasure.luau` | 8 | `RecordStore` | Eager direct require |
| `PlayerDataErasure.luau` | 9 | `RecordStoreV2` | Eager direct require |
| `PlayerDataErasureManifestBinding.luau` | 3 | `RecordStore` | `WaitForChild` followed by require |
| `PurchaseAuthorityMigrationRunner.luau` | 3 | `RecordStore` | `WaitForChild` followed by require |
| `PurchaseDataStoreAuthority.luau` | 7 | `RecordStore` | `WaitForChild` followed by require |
| `PurchaseEntitlementDataStoreAuthority.luau` | 3 | `RecordStore` | `WaitForChild` followed by require |
| `PurchaseReceiptProcessor.luau` | 2 | `RecordStore` | `WaitForChild` followed by require |
| `RecordStoreMaintenanceManifestBinding.luau` | 3 | `RecordStoreMaintenanceAtomicTombstone` | `WaitForChild` followed by require |
| `RecordStoreOutboxConsumerAdapter.luau` | 5 | `RecordStore` | `WaitForChild` followed by require |
| `RecordStoreOutboxConsumerAdapter.luau` | 6 | `RecordStoreV2` | `WaitForChild` followed by require |
| `RecordStoreOutboxMailboxAdapter.luau` | 2 | `RecordStore` | `WaitForChild` followed by require |
| `RecordStoreServices.luau` | 5 | `RecordStoreV2` | Eager direct require |
| `RecordStoreServices.luau` | 6 | `RecordStoreV2Acceleration` | Eager direct require |
| `RecordStoreServices.luau` | 7 | `RecordStoreMailboxV2Migration` | Eager direct require |
| `RecordStoreServices.luau` | 8 | `RecordStoreMailboxV2MigrationAdapter` | Eager direct require |
| `RecordStoreServices.luau` | 9 | `PurchaseDataStoreAuthority` | Eager direct require |
| `RecordStoreServices.luau` | 10 | `PurchaseAuthorityMigrationRunner` | Eager direct require |
| `RecordStoreServices.luau` | 11 | `PurchaseInventoryManifest` | Eager direct require |
| `RecordStoreServices.luau` | 12 | `PurchaseReceiptProcessor` | Eager direct require |
| `RecordStoreServices.luau` | 13 | `PurchaseEntitlementDataStoreAuthority` | Eager direct require |
| `RecordStoreServices.luau` | 14 | `PurchaseEntitlementReceiptCoordinator` | Eager direct require |
| `RecordStoreServices.luau` | 15 | `PurchaseEntitlementReceiptHandler` | Eager direct require |
| `RecordStoreServices.luau` | 16 | `RecordStoreMaintenanceRunner` | Eager direct require |
| `RecordStoreServices.luau` | 17 | `RecordStoreMaintenanceRobloxAdapter` | Eager direct require |
| `RecordStoreServices.luau` | 18 | `RecordStoreMaintenanceDataStoreAdapter` | Eager direct require |
| `RecordStoreServices.luau` | 19 | `RecordStoreMaintenanceAtomicTombstone` | Eager direct require |
| `RecordStoreServices.luau` | 20 | `RecordStoreMaintenanceManifestBinding` | Eager direct require |
| `RecordStoreServices.luau` | 21 | `RecordStoreApplicationInventory` | Eager direct require |
| `RecordStoreServices.luau` | 22 | `PlayerDataErasure` | Eager direct require |
| `RecordStoreServices.luau` | 23 | `PlayerDataErasureManifestBinding` | Eager direct require |
| `RecordStoreServices.luau` | 24 | `RecordStoreOutboxConsumerAdapter` | Eager direct require |
| `RecordStoreServices.luau` | 25 | `RecordStoreOutboxMailboxAdapter` | Eager direct require |

## Adjacency summary

```text
init.server.luau
  -> PlayerData
      -> PlayerDataCore

PlayerData
  -> PlayerDataCore
      -> RecordStore
      -> IntegerInfinityValue
      -> CodeNumValue (lazy)
      -> CodeNumFormatter (lazy)

PlayerDataErasure
  -> RecordStore
  -> RecordStoreV2

PlayerDataErasureManifestBinding
  -> RecordStore

PurchaseAuthorityMigrationRunner
  -> RecordStore

PurchaseDataStoreAuthority
  -> RecordStore

PurchaseEntitlementDataStoreAuthority
  -> RecordStore

PurchaseReceiptProcessor
  -> RecordStore

RecordStoreMaintenanceManifestBinding
  -> RecordStoreMaintenanceAtomicTombstone

RecordStoreOutboxConsumerAdapter
  -> RecordStore
  -> RecordStoreV2

RecordStoreOutboxMailboxAdapter
  -> RecordStore

CodeNumValue
  -> CodeNumFormatter (lazy)

RecordStoreServices
  -> RecordStoreV2
  -> RecordStoreV2Acceleration
  -> RecordStoreMailboxV2Migration
  -> RecordStoreMailboxV2MigrationAdapter
  -> PurchaseDataStoreAuthority
  -> PurchaseAuthorityMigrationRunner
  -> PurchaseInventoryManifest
  -> PurchaseReceiptProcessor
  -> PurchaseEntitlementDataStoreAuthority
  -> PurchaseEntitlementReceiptCoordinator
  -> PurchaseEntitlementReceiptHandler
  -> RecordStoreMaintenanceRunner
  -> RecordStoreMaintenanceRobloxAdapter
  -> RecordStoreMaintenanceDataStoreAdapter
  -> RecordStoreMaintenanceAtomicTombstone
  -> RecordStoreMaintenanceManifestBinding
  -> RecordStoreApplicationInventory
  -> PlayerDataErasure
  -> PlayerDataErasureManifestBinding
  -> RecordStoreOutboxConsumerAdapter
  -> RecordStoreOutboxMailboxAdapter
```

## All source nodes and direct-require status

| Source file | Direct requires |
|---|---|
| `src/CodeNum/init.luau` | None |
| `src/PlayerDataInitializer/CodeNumFormatter.luau` | None |
| `src/PlayerDataInitializer/CodeNumValue.luau` | CodeNumFormatter (lazy) |
| `src/PlayerDataInitializer/IntegerInfinityValue.luau` | None |
| `src/PlayerDataInitializer/PlayerData.luau` | PlayerDataCore |
| `src/PlayerDataInitializer/PlayerDataCore.luau` | RecordStore, IntegerInfinityValue, CodeNumValue (lazy), CodeNumFormatter (lazy) |
| `src/PlayerDataInitializer/PlayerDataErasure.luau` | RecordStore, RecordStoreV2 |
| `src/PlayerDataInitializer/PlayerDataErasureManifestBinding.luau` | RecordStore |
| `src/PlayerDataInitializer/PurchaseAuthorityMigrationRunner.luau` | RecordStore |
| `src/PlayerDataInitializer/PurchaseDataStoreAuthority.luau` | RecordStore |
| `src/PlayerDataInitializer/PurchaseEntitlementDataStoreAuthority.luau` | RecordStore |
| `src/PlayerDataInitializer/PurchaseEntitlementReceiptCoordinator.luau` | None |
| `src/PlayerDataInitializer/PurchaseEntitlementReceiptHandler.luau` | None |
| `src/PlayerDataInitializer/PurchaseInventoryManifest.luau` | None |
| `src/PlayerDataInitializer/PurchaseReceiptProcessor.luau` | RecordStore |
| `src/PlayerDataInitializer/RecordStore.luau` | None |
| `src/PlayerDataInitializer/RSConfig.luau` | None |
| `src/PlayerDataInitializer/RecordStoreApplicationInventory.luau` | None |
| `src/PlayerDataInitializer/RecordStoreMailboxV2Migration.luau` | None |
| `src/PlayerDataInitializer/RecordStoreMailboxV2MigrationAdapter.luau` | None |
| `src/PlayerDataInitializer/RecordStoreMaintenanceAtomicTombstone.luau` | None |
| `src/PlayerDataInitializer/RecordStoreMaintenanceDataStoreAdapter.luau` | None |
| `src/PlayerDataInitializer/RecordStoreMaintenanceManifestBinding.luau` | RecordStoreMaintenanceAtomicTombstone |
| `src/PlayerDataInitializer/RecordStoreMaintenanceRobloxAdapter.luau` | None |
| `src/PlayerDataInitializer/RecordStoreMaintenanceRunner.luau` | None |
| `src/PlayerDataInitializer/RecordStoreOutboxConsumerAdapter.luau` | RecordStore, RecordStoreV2 |
| `src/PlayerDataInitializer/RecordStoreOutboxMailboxAdapter.luau` | RecordStore |
| `src/PlayerDataInitializer/RecordStoreServices.luau` | 21 optional/application modules listed above |
| `src/PlayerDataInitializer/RecordStoreV2.luau` | None |
| `src/PlayerDataInitializer/RecordStoreV2Acceleration.luau` | None |
| `src/PlayerDataInitializer/init.server.luau` | PlayerData (eager child ModuleScript require) |

## Dependency-injection and child-script boundaries

- `RecordStoreServices.new(record_store, options)` receives the core RecordStore value as a parameter. It does not import the core directly. It validates that the injected table has `new` and `MailboxV2`, and that its SHA-256 helper is available.
- `RecordStoreV2` receives its core and mailbox dependencies through constructor arguments; no ModuleScript require edge was found in its source.
- `RecordStoreV2Acceleration` receives service/storage adapters by configuration; no ModuleScript require edge was found in its source.
- Maintenance, purchase and entitlement components often accept store/service adapters through constructor parameters and therefore have no import edge even though they depend on Roblox APIs or injected interfaces.
- `init.server.luau` eagerly requires the child ModuleScript `PlayerData` at line 4; it is not a plain child-Script reference.
- `PlayerDataCore` lazily requires CodeNumValue at line 63 and CodeNumFormatter at line 113. `CodeNumValue` also lazily requires CodeNumFormatter at line 104. The `CodeNumValue` factory separately resolves `ReplicatedStorage.CodeNum` by name before dynamically requiring it; this runtime lookup is not a statically resolvable local `script.Parent` edge.

## Architectural implications

1. The current core `RecordStore.luau` is a single-file persistence engine with no repository-local ModuleScript require edges; it optionally resolves the external `@lune/task` package for Lune/test scheduling paths. The redesign is primarily removal/consolidation of optional in-file subsystems, a new RSConfig entry point, and clearer public boundaries, not a multi-module dependency collapse inside the core.
2. The current PlayerData layer has a four-module dependency path: `init.server.luau` requires `PlayerData`, which requires `PlayerDataCore`, which requires RecordStore/IntegerInfinityValue and lazily requires CodeNumValue. This layer is not needed for the requested two-module core installation.
3. `RecordStoreServices` is the largest import hub and should not be part of the two-module package. Optional services need app-owned boundaries or deletion according to confirmed consumers.
4. Removing an adapter file may break other modules in `RecordStoreServices` or the outbox/erasure/maintenance adapters even when no core require is involved. Remove the dependency cluster atomically or move an app-specific cluster intact.
5. The 39 static edges are acyclic within this source snapshot. This does not prove the full game-level require graph is acyclic or that no external script references these children.

## Task 1 status

- Repository-local static direct require graph: enumerated.
- Lazy require: found and recorded.
- Dependency-injected constructor edges: documented where visible.
- Direct child-ModuleScript require from the initializer: documented.
- Full external application dependency graph: **unknown**, pending identification of consuming game repositories and their project layouts.
- Dynamic asset/module loading outside source: not exhaustively covered.

