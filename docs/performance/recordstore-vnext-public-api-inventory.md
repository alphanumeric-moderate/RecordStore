# RecordStore vNext public API inventory

## Snapshot and scope

- Repository: `alphanumeric-moderate/RecordStore`
- Reviewed source snapshot: `main` at `f9d7295095c4ea63d695524c8526fb798ba54f50`
- Implementation source snapshot: `58d809cd2b7371e000df1680ea5e375a461078d6` (the current `RecordStore.luau` and `RSConfig.luau` blobs below are unchanged from that source commit)
- `RecordStore.luau` source blob: `62db29d8868e2e2258286b34f4f0ba66902bfb50`
- `RSConfig.luau` source blob: `7e4254b66fdd61d3455147fef05816dbb328df13`
- Main implementation: `src/PlayerDataInitializer/RecordStore.luau`
- This is an exact source-surface inventory, not a final API design and not an external-consumer report.

The original main snapshot exports 48 Luau types. The current branch adds `Config` and `ProfileOverrides`, bringing the current type count to 50. It retains the 58-member `Record` instance type (9 state/data fields and 49 methods), a `RecordStore` module table, a `Mock` table, and embedded Mailbox/Streams/Publisher/Worker/TransientMessaging utility objects. The public module is frozen before return; its temporary `_internals` and `_scheduler_runtime` fields are removed before return. The current source has 41 root module exports: 21 direct property assignments and 20 public function declarations, including history, quarantine/erasure, scheduler administration, and lifecycle/diagnostic entry points. Nested service tables are exports on this same module, not separate required ModuleScripts.

All dispositions below are **preliminary**. A function or type being targeted for removal does not prove no external consumer exists. Task 2 must map every external caller and specify replacement/migration before changing the API.

## 1. Module-level RecordStore exports

| Export | Current role | Provisional disposition |
|---|---|---|
| `new` | Existing four-argument constructor `(store_name, scope, key, options)` plus additive `(config, profile_id, overrides?)` overload | Keep both overloads; the config path validates the same Options shape and snapshots configured defaults |
| `Mock` | Injected mock constructor and test utilities | Retain for tests; keep mock-only controls out of production surface where possible |
| `get_health_snapshot` | Scheduler/runtime diagnostic summary | Simplify or retain as a read-only diagnostic |
| `shutdown` | Stops admission and closes active records during BindToClose | Keep; core lifecycle contract |
| `get_session_status_async` | Non-authoritative read of session status | Review for core diagnostic value |
| `inspect_profile_async` | Read-only profile diagnosis/classification | Externalize if not required by core callers |
| `diff_profile_versions_async` | Read-only history comparison | Externalize if not required by core callers |
| `register_migration` | Register a schema migration | Keep only if schema migrations remain a core public responsibility |
| `preview_migration_async` | Read-only schema migration preview | Keep only if schema migrations remain in core |
| `enqueue_async` | Legacy durable queue append | Keep; separate from Mailbox V2 |
| `begin_mailbox_v2_migration_async` | Begin legacy mailbox migration/import | Remove with Mailbox V2 migration/import |
| `get_mailbox_v2_migration_status_async` | Read legacy mailbox migration status | Remove with Mailbox V2 migration/import |
| `get_mailbox_v2_migration_source_page_async` | Read source pages for mailbox migration | Remove with Mailbox V2 migration/import |
| `SHA256` | Exposes internal SHA-256 module | Remove as public API or replace with an intentional hashing utility contract |
| `DurableStreams` | Durable stream factory | Provisional keep; separate feature review required |
| `DurableStreamPublisher` | Buffered publisher client factory | Provisional keep; review against durable stream API |
| `DurableStreamWorker` | Consumer worker client factory | Provisional keep; review against durable stream API |
| `TransientMessaging` | Existing per-stream/partition wake-up client factory | Remove as a public adapter; replace its private wake-up path with the shared fixed-shard transport |
| `MailboxV2` | Embedded durable mailbox factory and related APIs | Remove as explicit redesign target |
| `is_retryable_result` | Result-code classification helper | Keep if useful to callers; otherwise internalize |
| `get_diagnostic_code` | Diagnostic code lookup | Keep if part of the supported diagnostics contract |
| `read_async` | Read a profile snapshot without opening a session | Keep as a bounded, read-only core operation; preserve validation and backend budget rules |
| `list_versions_async` | List DataStore version history | Keep only if version-history access remains a supported core capability; otherwise externalize without changing persisted profile formats |
| `get_version_async` | Read a specific historical version | Same decision as `list_versions_async`; no write authority |
| `get_version_at_time_async` | Read the version at a timestamp | Same decision as `list_versions_async`; retain bounded pagination/version limits |
| `get_quarantine_fence_status_async` | Inspect quarantine write-fence status | Externalize operational workflow only after replacement ownership is defined; preserve existing fence reads |
| `quarantine_profile_writes_async` | Install a profile write quarantine fence | Externalize only with an explicit migration path; do not remove write-fencing semantics |
| `mark_quarantine_release_pending_async` | Mark a fence for staged release | Externalize with quarantine operations; preserve fail-closed transition checks |
| `release_quarantine_fence_async` | Release a quarantine write fence | Externalize with quarantine operations; preserve generation/revision ownership checks |
| `get_erasure_status_async` | Inspect durable erasure progress | Externalize if erasure orchestration leaves the core; preserve active erasure write barriers and markers |
| `erase_user_data_async` | Execute the core erasure writer path | Externalize only with a proven replacement for write fencing, coverage verification and replay recovery |
| `purge_erased_versions_async` | Purge historical versions after erasure | Externalize as an operations adapter; retain its coverage/eligibility checks in the replacement |
| `configure_scheduler_policy` | Change scheduler policy | Keep as a compatibility entry point during the internal scheduler redesign; do not expose queue internals in RSConfig |
| `configure_scheduler_rollout` | Change scheduler rollout/shadow policy | Keep as a compatibility entry point until all callers have migrated |
| `set_scheduler_enabled` | Enable or disable scheduler administration | Keep as a compatibility entry point; define its shutdown/admission interaction |
| `schedule_work` | Submit a work item to the current public scheduler | Keep only as a compatibility facade while its callers are identified; new application APIs should not depend on scheduler internals |
| `get_scheduler_snapshot` | Read scheduler counters and state | Keep or simplify as read-only diagnostics; bound output size |
| `compare_scheduler_shadow` | Read scheduler shadow comparison | Keep only as diagnostic compatibility while shadow scheduling is retired |
| `replay_scheduler_trace` | Replay a scheduler trace for diagnosis | Externalize or retire after proving no supported consumer uses it; it must not affect production persistence state |

| `get_server_id` | Return the current server JobId | Keep only as a diagnostic identity accessor; it grants no authority |
| `is_shutting_down` | Report process shutdown state | Keep as lifecycle diagnostics; it grants no authority |

The 21 direct public property assignments are at source lines 14,210; 18,572; 20,476; 20,883; 20,896; 21,334; 21,341; 21,690; 21,698–21,700; 21,841; 21,883; and 26,605–26,612. The 20 public function declarations are at lines 12,350; 12,489; 12,577; 12,650; 13,664; 13,673; 13,690; 13,707; 13,720; 13,730; 13,744; 18,123; 18,128; 18,154; 18,161; 18,199; 18,218; 18,222; 22,265; and 22,269. Together these are 41 root exports. `_internals` is temporarily assigned at line 18,628 but removed before module return; `_scheduler_runtime` is also removed. The scheduler policy/rollout functions are public compatibility entry points today; the internal queue representation and request governor are not exported.

## 2. Record instance contract

The current exported `Record` type has 58 members. The first nine are data/state properties; the remaining 49 are methods.

### State and data fields

`Data`, `State`, `Key`, `Generation`, `Revision`, `CreatedAt`, `UpdatedAt`, `Tombstoned`, `LastError`.

### Method inventory

| Method | Current purpose | Provisional disposition |
|---|---|---|
| `Open` | Open or recreate a session | Keep; core lifecycle |
| `Get` | Return a defensive copy of profile data | Keep; core read/copy contract |
| `GetKey` | Return profile key | Keep |
| `GetState` | Return lifecycle state | Keep |
| `GetRevision` | Return durable revision | Keep |
| `GetGeneration` | Return fencing generation | Keep; don't remove fencing semantics |
| `IsOpen` | Report session state | Keep |
| `GetBackendInfo` | Read backend version/metadata view | Review necessity |
| `GetLastSaved` | Return last confirmed durable snapshot | Keep; save reconciliation contract |
| `IsDirty` | Report local unsaved mutations | Keep |
| `CanMutate` | Check whether mutations are permitted | Keep; ownership/fencing safety |
| `GetDurabilityStatus` | Return durability risk and pending write status | Keep or simplify; core observability |
| `GetLastError` | Return structured last error | Keep |
| `GetHandoff` | Return current handoff status | Replace/remove if old handoff messaging isn't retained |
| `SubscribeChanges` | Subscribe to profile change notifications | Review; bounded observer queue/lifecycle required |
| `GetUserIds` | Return associated UserIds | Keep if DataStore UserIds remain supported |
| `SetUserIds` | Replace associated UserIds | Keep if supported |
| `AddUserId` | Add associated UserId | Keep if supported |
| `RemoveUserId` | Remove associated UserId | Keep if supported |
| `GetMetadata` | Return profile metadata | Keep |
| `SetMetadata` | Replace profile metadata | Keep |
| `UpdateMetadata` | Callback-based metadata mutation | Keep only with explicit callback replay/yield contract |
| `Touch` | Mark record as changed | Keep if required |
| `Update` | Callback-based data mutation | Keep; define atomicity, purity and no-yield expectations |
| `Patch` | Apply typed patch operations | Keep only if a compact API is valuable and tested |
| `Reconcile` | Reconcile data with a template | Keep only if a compact API is valuable and tested |
| `Save` | Persist a snapshot | Keep; core persistence |
| `TransactAsync` | General-purpose idempotent profile business transaction | Remove as explicit redesign target; keep core persistence write IDs/reconciliation |
| `GetTransactionStatusAsync` | Read business transaction receipt status | Remove with general transaction receipt ledger |
| `ApplyInboxAsync` | Commit an inbox message through a reducer | Remove as explicit redesign target |
| `CommitWithOutboxAsync` | Commit data plus transactional outbox events | Remove as explicit redesign target |
| `GetOutboxAsync` | Read pending/delivered outbox events | Remove as explicit redesign target |
| `DispatchOutboxAsync` | Dispatch outbox events through a callback | Remove as explicit redesign target |
| `PruneOutboxAsync` | Prune delivered outbox entries | Remove as explicit redesign target |
| `MessageAsync` | Publish profile takeover/message hints | Keep the signature; replace per-profile topics with the private fixed-shard advisory transport |
| `GetIdentity` | Return store/scope/key identity | Keep only with strict secret/identifier exposure review |
| `GetMailboxOwner` | Construct durable mailbox owner identity | Remove with Mailbox V2 |
| `CreateMailboxStoreAdapter` | Build a mailbox DataStore adapter | Remove with Mailbox V2 |
| `BindMailboxV2Async` | Bind an external Mailbox V2 instance | Remove with Mailbox V2 |
| `EnqueueAsync` | Append to the separate legacy durable queue | Keep; not the Mailbox V2 API |
| `ProcessQueueAsync` | Process the separate legacy durable queue | Keep its existing bounded processing semantics |
| `GetQueueAsync` | Read pending legacy queue messages | Keep |
| `GetDeadLettersAsync` | Read legacy queue dead letters | Keep |
| `ClaimDeadLetterAsync` | Claim a legacy queue dead letter | Keep |
| `ReplayDeadLetterAsync` | Replay a claimed legacy queue dead letter | Keep |
| `DiscardDeadLetterAsync` | Discard a claimed legacy queue dead letter | Keep |
| `Close` | Release session and stop record lifecycle | Keep; core lifecycle |
| `Delete` | Tombstone/delete a profile | Keep only with explicit non-resurrection/fencing semantics |
| `Stats` | Return record counters/state summary | Simplify or retain as read-only diagnostics |

The authoritative signatures are in the `export type Record` block at lines 7,938–7,997 of the current source. The table records every name; Task 2 must create the full signature matrix including parameter optionality, callback contracts, yielding, return unions and copy guarantees. The proposed config-first constructor is additive; the existing four-argument constructor and `Open(default_data, recreate?)` remain supported.

## 3. Current constructor options

The current `Options` type contains the following fields:

| Field | Current role | Provisional disposition |
|---|---|---|
| `schema_version` | Application data schema | Keep |
| `migrations` | Schema migration callbacks | Keep only if migrations remain core |
| `validator` | Profile data validation callback | Keep with replay-safe, non-yielding contract |
| `legacy_decoder` | Explicit legacy payload decoder | Keep for supported compatibility |
| `user_ids` | DataStore UserIds | Keep if supported |
| `metadata` | DataStore metadata | Keep |
| `autosave_interval` | Autosave cadence | Keep with validated bounds |
| `max_dirty_age_seconds` | Maximum dirty-data age | Keep or simplify into durability policy |
| `durability_mode` | `balanced`, `durability_first`, `read_only_on_risk` | Review and simplify after scheduler/save contract |
| `lease_recovery_enabled` | Recovery behavior | Keep only if separate from mandatory ownership safety |
| `lease_duration`, `lease_renewal` | Session lease timing | Keep with cross-field validation |
| `retry_attempts` | Retry policy | Keep with explicit unknown-outcome handling |
| `operation_deadline` | Operation deadline | Keep |
| `shutdown_deadline`, `shutdown_attempts` | Shutdown bounds | Keep |
| `budget_wait` | DataStore budget wait | Keep or merge into governor policy |
| `messaging_enabled` | Messaging toggle | Keep optional |
| `takeover_enabled`, `takeover_wait` | Legacy takeover-message/handoff configuration | Replace with new advisory transport semantics |
| `message_topic_prefix` | Current dynamic topic prefix | Replace with validated namespace/shard configuration |
| `durable_queue_enabled`, `queue_store_name`, `queue_poll_interval`, `queue_lease_duration`, `queue_max_messages`, `queue_max_bytes`, `queue_max_attempts` | Legacy durable queue configuration | Keep while the separate queue API is supported; not part of the newcomer RSConfig sample unless needed |
| `transactional_operations_enabled` | General-purpose transaction API toggle | Remove with generic business transaction API |
| `on_event` | General event observer | Review |
| `on_message` | Message callback | Replace or align with fixed-shard transport |
| `on_queue_message`, `on_queue_message_async` | Durable queue callbacks | Keep with the separate legacy queue API |

The current options type is defined at source lines 7,621–7,655. This is not an endorsement of the existing constructor shape. The target `RSConfig.luau` should be a small declarative table, with runtime validation and normalization entirely inside the core ModuleScript.

## 4. Mock API

The current exported `RecordStore.Mock` object has 38 fields:

`new`, `new_client`, `reconcile`, `renew`, `get_session_status_async`, `inspect_profile_async`, `diff_profile_versions_async`, `preview_migration_async`, `read_async`, `get_erasure_status_async`, `erase_user_data_async`, `purge_erased_versions_async`, `get_quarantine_fence_status_async`, `quarantine_profile_writes_async`, `mark_quarantine_release_pending_async`, `release_quarantine_fence_async`, `claim_queue_message`, `dead_letter_queue_message`, `list_versions_async`, `get_version_async`, `get_version_at_time_async`, `enqueue_async`, `begin_mailbox_v2_migration_async`, `get_mailbox_v2_migration_status_async`, `get_mailbox_v2_migration_source_page_async`, `seed_queue_raw`, `seed_legacy_queue`, `get_queue_raw`, `seed_record_raw`, `get_record_raw`, `get_record_version_raw`, `set_test_clock`, `set_update_replay`, `set_update_failures`, `set_before_next_update`, `set_update_commit_then_failures`, `set_get_failures`, `reset`.

The exact current count from the source object is 38 fields. Three fields are Mailbox V2 migration entry points (`begin_mailbox_v2_migration_async`, `get_mailbox_v2_migration_status_async`, and `get_mailbox_v2_migration_source_page_async`) and are removed with that API, leaving 35 proposed fields. The remaining list includes version reads, erasure/quarantine helpers, queue fault injection and persistence test controls. These are Mock-only tools, not production RecordStore methods. Queue-specific mock helpers remain with the separate durable queue. Keep production APIs independent of Mock-only knobs.

## 5. Embedded Mailbox V2 API surface

The `RecordStore.MailboxV2` export exposes a factory and mailbox instances. Non-underscore method names currently include:

`new`, `BindWakeups`, `SetLeaseRenewalScheduler`, `GetOwner`, `GetActiveRecord`, `EnqueueAsync`, `ImportLegacyAsync`, `ImportLegacyDeadLetterAsync`, `GetDeliveryAsync`, `GetQueueAsync`, `RenewClaimAsync`, `ProcessNextAsync`, `RecoverAsync`, `GetDeadLettersAsync`, `ReplayDeadLetterAsync`, `DiscardDeadLetterAsync`, `GetStatsAsync`, `ReclaimAsync`, `MaintenanceAsync`, `MockStore`.

The implementation also has underscore-prefixed helpers reachable on the instance metatable. Treat these as implementation details, but inventory them during the function review. All Mailbox V2 instance APIs and its migration/import adapters are explicit removal targets. This is distinct from the legacy per-profile RecordStoreQueue API, which remains supported. Mailbox V2's existing durable keys and profile sidecars are compatibility evidence, not disposable data.

## 6. Durable Streams API surface

Durable Streams is separate from the Mailbox V2 feature removal and remains provisional until Task 2 confirms whether it belongs in the core distribution.

| Object | Methods |
|---|---|
| `RecordStore.DurableStreams` | `new`, returns a client |
| Stream client | `OpenStreamAsync` |
| Stream instance | `GetPartition`, `PublishAsync`, `PublishBatchAsync`, `GetProducerSequenceAsync`, `RegisterConsumerGroupAsync`, `RemoveConsumerGroupAsync`, `PruneAsync`, `GetRetentionStateAsync`, `ClaimConsumerAsync`, `RenewConsumerAsync`, `ConsumeBatchAsync`, `ReleaseConsumerAsync` |
| `RecordStore.DurableStreamPublisher` | `OpenAsync`, returns publisher client |
| Publisher client | `Enqueue`, `FlushAsync`, `CloseAsync`, `GetPendingCount` |
| `RecordStore.DurableStreamWorker` | `Open`, returns worker client |
| Worker client | `GetStatus`, `Start`, `Wake`, `StopAsync` |

The stream/partition wake-up adapter is part of the old transient messaging surface, not the durable stream records. The new fixed-shard transport should replace wakeups only; it must not change stream sequence, retention, segment, consumer-cursor or lease formats without a separate migration plan.

## 7. Existing TransientMessaging API surface

The currently exported `RecordStore.TransientMessaging` object has the following old wake-up surface, which will be removed in favor of a private fixed-shard transport. The public `Record:MessageAsync` signature remains supported:

- `new(messaging_service, http_service, options?)`
- Client `PublishStreamWakeup(stream, partition, sequence?)`
- Client `SubscribeStreamWakeups(stream, partition, handler)`
- Client `Close()`

It uses per-stream/partition hashed topics with an envelope version 1. It has a 1,024-byte configured ceiling and currently permits one subscription per stream/partition call. This is to be replaced by a shared fixed-shard advisory notifier, not retained as a parallel messaging subsystem.

## 8. All exported Luau type names

The 48 names below are exported by the original main snapshot. The current branch adds `Config` and `ProfileOverrides`, for 50 exported names. This list includes types associated with APIs proposed for removal so they are not accidentally overlooked.

**Core/data/session:** `Metadata`, `JsonValue`, `SessionState`, `ResultCode`, `Record`, `Options`, `Config`, `ProfileOverrides`, `Snapshot`, `DurableSnapshot`, `BackendInfoView`, `SessionStatus`, `RecordError`, `HandoffStatus`, `HandoffResult`.

**Callbacks/observers/events:** `Migration`, `Validator`, `LegacyDecoder`, `Observer`, `ChangeEvent`, `ChangeObserver`, `ChangeSubscription`, `MessageObserver`, `QueueObserver`.

**Diagnostics and inspection:** `DiagnosticPhase`, `ProfileDoctorClassification`, `ProfileDoctorOptions`, `ProfileInspection`, `ProfileDiffChange`, `ProfileVersionDiff`.

**Migrations/history:** `MigrationRegistration`, `MigrationPreviewOptions`, `MigrationPreviewStep`, `MigrationPreview`, `HistoryEntry`.

**Legacy durable queue / dead letters (retained):** `QueueMessage`, `DeadLetterMessage`, `MockQueueClaim`.

**Transactions and outbox:** `TransactionStatus`, `TransactionReceiptStatusCode`, `TransactionReceiptStatus`, `TransactionOptions`, `OutboxEventSpec`, `OutboxEvent`, `OutboxDispatcher`, `TransactionReducer`.

**Patch and data protection:** `PatchOperation`, `ErasureStatus`, `ErasurePurgeProgress`, `QuarantineFenceStatus`.

## 9. Task 1 / Task 2 implications and unresolved items

1. The module exposes feature APIs both on the top-level `RecordStore` table and on returned Record instances. Removing one does not remove the other; all exports must be checked.
2. `Options` currently mixes persistence, messaging, durable queue, generic transaction, callbacks and scheduler policy. Newcomer `RSConfig` should only contain stable product configuration. Internal and test-only options should not leak into it.
3. `RecordStore.Mock` exposes 38 controls, including the version-read, erasure/quarantine, and queue test helpers; three Mailbox V2 migration entries are removed, leaving 35. These helpers do not create public production version-read/erasure/quarantine APIs.
4. Durable Streams is not included in the explicit list of removed features. Its public status must be decided before implementation.
5. `get_server_id` and `is_shutting_down` are currently assigned during Mock initialization rather than in the obvious module export block. Confirm whether callers use them and whether this is intentional before changing.
6. No repository-local consumer call sites outside source/tests/examples have yet been exhaustively mapped. This inventory is not evidence that external games do not use these APIs.
7. Exported method signatures are read from source annotations; runtime values still require validation. Callback replay/yield semantics and copy ownership rules need separate documented contracts.

## Acceptance status

- Original exported type names: 48 enumerated; current branch: 50 including `Config` and `ProfileOverrides`.
- Record members: 58 enumerated.
- Options fields: 33 enumerated.
- Mock members: 38 enumerated; 35 remain after the three Mailbox V2 migration functions are removed.
- RecordStore module exports: 23 enumerated (21 direct assignments plus `get_server_id` and `is_shutting_down`).
- Mailbox/Streams/Publisher/Worker/TransientMessaging method names: enumerated above.
- Final disposition and external-call-site compatibility review: not complete; owned by Task 2 after the external caller inventory is resolved.


## Compatibility scope correction

The legacy durable per-profile queue stored under the `RecordStoreQueue` key family is distinct from embedded Mailbox V2. Keep its constructor options, public queue methods, static `enqueue_async`, queue mock helpers, and format readers/writers during this redesign. Remove Mailbox V2 migration/import APIs and adapters only. Preserve and enforce any historical queue freeze/retirement markers already written by a prior Mailbox V2 migration; remove their writer, not the read-side guard that prevents reactivation of a frozen queue.

The public messaging API remains `Record:MessageAsync` with the current configured `on_message` callback. The fixed-shard transport is an internal implementation replacement. The standalone public `TransientMessaging` wake-up adapter is removed, while Durable Streams remains supported provisionally.



## Current branch additive constructor surface

The current branch adds two exported types:

~~~luau
export type Config = {
    store_name: string,
    scope: string,
    key_prefix: string,
    default_data: JsonValue,
    options: Options,
}

export type ProfileOverrides = {
    user_ids: { number }?,
    metadata: Metadata?,
}
~~~

It adds an overload without removing the existing constructor:

~~~luau
RecordStore.new(config: Config, profile_id: string, overrides: ProfileOverrides?): Record
RecordStore.new(name: string, scope: string, key: string, options: Options): Record
~~~

The matching `RecordStore.Mock.new` overloads accept the same forms. The config-first constructor validates the full config/options/override field sets, composes `key_prefix .. profile_id` exactly once, calls the existing `normalize_options`, and stores a detached default-data snapshot privately. The snapshot is cached by weak config-table identity and recursively frozen, so all records created from the same config table share one immutable template; `Open()` deep-copies that template into each profile. `Open(explicit_default, recreate)` still takes precedence; `Open()` falls back to the stored config default. The original four-argument path passes no configured default and otherwise follows its prior code path.

The constructor regression requires the actual shipped `RSConfig` module, verifies that the root/default/options tables are frozen, checks the physical-key byte limit before concatenation, validates the configured store/defaults, proves same-config template isolation across profiles, and retains the legacy constructor tests. `RobloxShim` exposes and loads the same source module at `ServerScriptService.RSConfig` through a typed, runtime-validated cache. The Reconcile no-op regression verifies stale `Record.Data` references cannot mutate the replacement profile table. The sidecar regression recursively compares the complete v3 sidecar tree before and after Open/Save/Close. These regressions have completed in the current-head workflow; see the test/benchmark inventory for exact run IDs and outcomes.
