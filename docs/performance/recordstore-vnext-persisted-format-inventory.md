# RecordStore vNext persisted-format and compatibility inventory

## Scope and provenance

- Repository: `alphanumeric-moderate/RecordStore`
- Branch: `redesign/two-module-core-and-messaging-2026-12-25`
- Source snapshot audited: `main` at `f9d7295095c4ea63d695524c8526fb798ba54f50`
- Implementation/test source head reviewed: `1be6677845019a7f0c37db2cc0ac4fc70cdabc2d` (later PR commits after this point are documentation/workflow-only).
- Current `RecordStore.luau` blob: `62db29d8868e2e2258286b34f4f0ba66902bfb50`.
- The PR adds a config constructor and immutable default-template cache; no persisted envelope, sidecar, durable queue or Durable Streams transform/schema/key builder was changed by that constructor slice.
- Source reviewed: `src/PlayerDataInitializer/RecordStore.luau`, `RecordStoreV2.luau`, the mailbox, maintenance, purchase and player-data adapters, and `src/CodeNum/init.luau`.

This is an inventory of formats and key families found in source. It is not proof that every format is deployed in production. Deployment prevalence, store names, scopes and optional adapter configuration must be established from the consuming game before any data migration or deletion. Where an exact schema was not confirmed, the entry is marked as such instead of being inferred.

## Non-negotiable migration rule

Removing an API or stopping a writer does not authorize deleting the corresponding DataStore keys, erasing embedded fields, or rejecting old profile envelopes. The first implementation must:

1. Keep the existing profile identity tuple (DataStore name, scope, key) and current envelope readable.
2. Preserve unknown-but-supported sidecar data and legacy fields through read, mutation, save, lease renewal and close paths.
3. Fail closed for malformed, corrupt, conflicting or future-version records.
4. Never convert an unrecognized record into a fresh default profile.
5. Retire old queue/mailbox writers only after the application-specific deployment and rollback plan is explicit.
6. Perform no bulk key deletion, queue draining, migration, compaction or "cleanup" as a side effect of opening a profile.

The new two-module package should own current profile persistence and the new advisory transport. Historical stores may remain populated after their old APIs are removed. Historical data retirement is a separate, explicit operation with its own inventory, access controls, dry run and verification.

## 1. Authoritative profile store

### Identity and key layout

RecordStore currently supports two constructor paths. They use the same persisted envelope and ownership protocol, but their profile-key inputs differ:

| Constructor | DataStore name and scope | Input key | Physical profile key |
|---|---|---|---|
| Legacy `RecordStore.new(name, scope, key, options)` | Caller-supplied | Complete key argument | Exactly the supplied `key`; no prefix is added |
| Additive `RecordStore.new(config, profile_id, overrides?)` | `config.store_name` and `config.scope` | Logical profile identifier | `config.key_prefix .. profile_id` |

Both paths validate the final physical profile key as 1–50 bytes before any DataStore operation. The config-first path must check `#key_prefix <= 50` and `#profile_id <= 50 - #key_prefix` before concatenating; it must not allocate an arbitrarily large temporary key and only then reject it. Empty scopes are allowed; store name must be 1–50 bytes and scope at most 50 bytes.

The checked-in `RSConfig.luau` uses:

| Setting | Example value |
|---|---|
| `store_name` | `PlayerData_Test1` |
| `scope` | `global` |
| `key_prefix` | `Player_` |
| `options.schema_version` | `1` |

These are application settings, not hard-coded core defaults. In the additive config-first path, the core constructs the physical key by applying the prefix exactly once. Do not manually prefix the identifier in the game bootstrap as well.

### Current canonical envelope

Current core writes use implementation version 2 when transaction sidecars are absent. The storage encoder writes an envelope with these fields:

| Field | Meaning |
|---|---|
| `implementation_version` | Internal RecordStore envelope implementation version |
| `schema_version` | Application schema version |
| `revision` | Monotonic profile revision used for conditional mutation and save reconciliation |
| `fencing_generation` | Ownership generation used to reject stale sessions |
| `created_at`, `updated_at` | Profile timestamps |
| `write_id` | Identity for the most recent durable write, used in write reconciliation |
| `non_finite_numbers` | Encoded markers needed to restore supported non-finite values inside the profile payload |
| `data` | Application profile data |
| `user_ids` | Associated Roblox UserIds, when present |
| `tombstone` | Deletion marker and generation, when the profile has been deleted |
| `session` | Current session lease and ownership details, when a session is active |
| `sidecars` | Versioned transaction sidecars, present only for implementation version 3 records |

The profile data is JSON-validated and copied at the storage boundary. The current implementation also stores DataStore key metadata using the internal metadata names `__rs:w`, `__rs:g`, `__rs:r` and `__rs:t` for write identity, generation, revision and session token respectively. Keep these names and their meanings stable until a deliberate metadata migration is designed.

Session metadata in the envelope contains ownership data such as the session token, generation, server JobId, PlaceId and lease expiry. It is not an application field and must not be exposed as a client-controlled ownership claim.

### Implementation versions and sidecars

| Envelope implementation | Current handling | Compatibility requirement |
|---:|---|---|
| 1 | Supported legacy/current transition format | Keep the parser and migration behavior until no deployed profile can contain it |
| 2 | Current canonical profile envelope | Preserve as the normal storage contract |
| 3 | Readable only with the version-1 transaction sidecar protocol | Must remain readable and safely preservable even after transaction/inbox/outbox APIs are removed |
| Greater than 3 | Rejected as a future implementation version | Continue failing closed |

Version 2 requires `non_finite_numbers` metadata and rejects an unexpected `sidecars` field. Version 3 requires a valid sidecar payload. The sidecar protocol itself is version 1 and contains:

- `inbox_receipts`, bounded to 256 entries.
- `transaction_receipts`, bounded to 256 entries.
- `outbox_events`, bounded to 128 entries.
- A maximum encoded sidecar size of 48,000 bytes.

The current sidecar format records request identities, committed revisions, creation and expiry times, transaction results, and delivery state. Outbox entries also carry destination store, scope and profile key information. The generic inbox, transaction and outbox APIs are explicit removal targets in the redesign. The persisted fields are not automatically removable.

**Required decision before implementation:** the vNext parser/serializer must preserve a version-3 sidecar block exactly enough that ordinary profile updates, saves and lease changes do not discard it. The first safe choice is opaque, bounded preservation with no new sidecar writes. A later one-time downgrade or removal would require an explicit migration, evidence that all deployed readers understand it, and a rollback plan. Do not silently rewrite a version-3 envelope to version 2 while dropping sidecars.

### Older profile formats accepted by the current parser

The current parser has legacy handling for at least these layouts:

| Legacy form | Recognizing fields | Current behavior |
|---|---|---|
| Marker envelope | `__recordStore = "RecordStore"`, `format = 1`, `revision`, `fence`, `commitId`, `deleted`, `version`, and optional `data` | Validates required identity/version fields, then converts to the in-memory canonical envelope. Deleted records become tombstones. |
| Earlier RecordStore envelope | `format = "RecordStore"`, legacy `generation`, `payload`, `deleted`, `last_operation_id`, `schema_version`, `revision`, timestamps and optional `user_ids` | Canonicalizes and validates the legacy envelope before normal handling. |
| Application-defined raw payload | No RecordStore envelope marker | Only handled through an explicitly supplied legacy decoder. Not a reason to invent a new profile or default. |

Legacy marker conversion may synthesize initial envelope timestamps and a first fencing generation because the legacy record does not contain the current lease model. Do not broaden these conversions without targeted fixtures. The parser explicitly rejects legacy data whose ownership cannot be verified.

### Reserved profile fencing data

The core defines the following reserved names and versions:

| Constant | Value |
|---|---|
| Quarantine fence field | `__recordstore_quarantine_fence_v1` |
| Quarantine fence implementation version | `2147483646` |
| Erasure fence field | `__recordstore_erasure_fence` |
| Erasure fence implementation version | `2147483647` |

These are operational safety markers, not ordinary player fields. Preserve them until the quarantine and erasure lifecycle has been separately reviewed. Their exact production usage must be checked against deployed manifests and consuming application configuration before any change.

## 2. Legacy durable per-profile queue

The current RecordStore implementation includes an older queue service separate from the authoritative profile envelope.

| Property | Current source behavior |
|---|---|
| Default DataStore name | `RecordStoreQueue` |
| Scope | Always the same scope passed for the profile; there is no independent queue-scope option |
| Legacy key family | `q:` plus a hash of profile identity |
| Current key family | `q2:` plus a profile identity hash pair |
| Legacy queue format | Version 1 |
| Current queue formats | Implementation versions 2 and 3 |
| Freeze/retirement version | Version 4 |
| Version 3 addition | Dead-letter collection |
| Version 4 markers | `RecordStore.MailboxV2Freeze.v1` and `RecordStore.LegacyQueueRetired.v1` |

Queue records include the owner tuple (store name, scope and profile key), messages, retry and replay metadata, timestamps and lock tokens. Version 3 also includes dead letters. The version-4 markers prevent legacy queue writes during migration or retirement. They are not a general profile-envelope version.

The legacy per-profile `RecordStoreQueue` APIs and formats are retained separately from Mailbox V2. Preserve queue reads, writes, processing, retry/dead-letter handling, callbacks, and the version-4 freeze/retirement-marker checks. Only the Mailbox V2 migration/import APIs and their adapters are explicit queue-adjacent removal targets. Do not delete `RecordStoreQueue` keys, remove markers, disable queue processing, or reuse queue prefixes in this redesign.

## 3. Embedded Mailbox V2

The current `RecordStore.luau` embeds Mailbox V2 directly. It is a separate durable messaging data model, not the profile envelope itself.

| Property | Current source behavior |
|---|---|
| Mailbox schema version | `2` |
| Owner identity | Store name, scope, profile key and optional UserId |
| Key construction | Owner identity and route identity are hashed before key construction |
| Active manifest keys | `mf2-` |
| Active segment keys | `si2-` |
| Dead-letter manifest keys | `md2-` |
| Dead-letter segment keys | `di2-` |
| Preparation-shard registry | `pr2-` |
| Idempotency routes | `m2i-` |
| Generated message routes | `m2g-` |
| Legacy V3 import routes | `m2l-` |
| Ordered-message state | `m2o-` |

These keys are stored through the store adapter supplied to Mailbox V2. Do not assume all deployments use a single fixed DataStore name. The embedded implementation includes manifests, segmented message storage, dead-letter storage, preparation registries, idempotency routes, legacy import routes and durable ordering reservations.

Mailbox V2, its migration adapter and the legacy V3-to-V2 migration/import features are explicit removal targets. The new transport must be a best-effort MessagingService notification path and must not reuse these durable message tables as its normal path. This does not mean deleting already-written `mf2-`, `si2-`, `md2-`, `di2-`, `pr2-`, `m2i-`, `m2g-`, `m2l-` or `m2o-` records. Do not write new values to them after retirement, and preserve their data for a separately approved export/retention decision.

## 4. RecordStoreV2 optional durable service stores

`RecordStoreV2.luau` contains several opt-in services which receive a caller-provided store/adapter. The key families below are separate from the primary profile envelope. They must not be merged into the two-module core simply because they currently require RecordStore utilities.

| Key family | Value purpose | Observed key construction / schema |
|---|---|---|
| `rv2t-` | Durable operation trace events | `rv2t-` + digest(operation ID); row version 1; retains a bounded list of up to 128 events |
| `rv2m-` | Durable schema migration manifest | `rv2m-` + digest(store name + ":" + migration ID); manifest version 1 |
| `rv2q-` | Quarantine audit manifest | `rv2q-` + digest(profile identity text); manifest body includes identity and audit/release state |
| `rv2s-` | Cross-profile saga / transfer state | `rv2s-` + digest(transfer ID); saga row version 1 |
| `rv2erase-u` | User-data erasure manifest | `rv2erase-u` + UserId |
| `rv2p-` | Projection entity state | `rv2p-` + digest(projection name + ":" + entity ID); projection version is caller registered |
| `rv2rb-` | Projection rebuild checkpoint | `rv2rb-` + digest(projection name + ":" + rebuild ID); checkpoint version must match the registered projection version |
| `rv2u-` | Unique reservation | `rv2u-` + digest(namespace + ":" + unique value) |

These services are not all part of the requested feature removal. The user explicitly requested removal of Mailbox V2, inbox, generic business transactions and outbox delivery. Saga/transfer, purchase receipt, projection/rebuild, erasure, quarantine, repair and migration workflows are app/domain/operations capabilities. Their initial disposition is to move outside the two-module package or retire only after caller and deployment checks, not to erase their stores. Do not claim they are unused until application repositories and actual call sites have been searched.

The `RecordStoreV2` module also reserves application profile data namespaces beginning with:

- `__recordstore_`
- `__recordstore_v2_`

These reserved user-data names are used to protect V2-managed metadata from ordinary profile writes. Preserve collision protection and treat any key beginning with these prefixes as reserved until a targeted sub-audit identifies the remaining formats and safe migration path.

## 5. Durable Streams

Durable Streams is distinct from Mailbox V2 and is not one of the explicitly requested removals in the current design. The redesign spec retains stream functionality provisionally while consolidating its implementation and aligning all cross-server hints with one transport.

The current durable stream key families are:

| Key family | Purpose | Key construction |
|---|---|---|
| `rs2m` | Stream manifest | `rs2m` + stream hash |
| `rs2h` | Partition head | `rs2h` + stream hash + base36(partition) |
| `rs2g` | Consumer-group registry | `rs2g` + stream hash |
| `rs2s` | Segmented event storage | `rs2s` + stream hash + fixed-width base36(partition) + fixed-width base36(segment ID) |
| `rs2c` | Consumer cursor / lease state | `rs2c` + first 36 hex characters of SHA-256(stream hash + NUL + group + NUL + partition) |

All five persisted record families currently require format version 3. The parser fails closed for missing, malformed, or unsupported formats; no version-1 or version-2 Durable Streams decoder was found in the inspected implementation. The manifest is created by `OpenStreamAsync` and pins the immutable stream configuration. Its fields are:

- `format = 3`, `stream`, and `partitions`;
- `max_segment_messages`, `max_segment_bytes`, `max_payload_bytes`, `max_batch_messages`;
- `max_retained_segments`, `min_segment_age_seconds`, and optional `max_segment_age_seconds`.

An existing manifest must match each configured field exactly. Changing partition count or any pinned size/retention setting therefore produces a configuration conflict instead of silently rewriting the stream definition.

The detailed record schemas are:

| Family | Required fields and invariants |
|---|---|
| Manifest (`rs2m`) | Format 3; stream identity; partition count; max segment message/byte limits; max payload bytes; max batch size; max retained segments; minimum segment age; optional maximum segment age. The manifest is created only if missing, then compared field-by-field on each open. |
| Partition head (`rs2h`) | Format 3; stream; partition; active segment; next sequence; retained segment and sequence; cleanup segment; retention generation; producer checkpoint map; producer-state digest. Retained/cleanup segments cannot move ahead of the active segment or violate the retained floor. |
| Segment (`rs2s`) | Format 3; stream/partition/segment identity; created time; first/last sequence; exact byte count; sealed flag; chain-integrity digest; segment-integrity digest; dense message array; producer checkpoint map. Message sequences must be contiguous and match the segment range. Event IDs are unique inside a segment. |
| Consumer-group registry (`rs2g`) | Format 3; stream; dense group array; per-partition retention floors; maintenance lease owner/generation/expiry. A maximum of 16 groups is supported. Each group records name, retention protection, removal state, start mode, optional explicit segment/offset, and one segment/offset position per partition. |
| Consumer cursor (`rs2c`) | Format 3; stream; group; partition; segment/offset; fencing generation; optional owner token; lease expiry. The cursor record is the durable consumer claim/checkpoint. There is no separate persisted claim key. |

Each stored segment message contains sequence, event ID, payload, payload digest, payload byte count, creation time, and optional producer ID/producer sequence. Producer checkpoints store the producer's latest producer sequence, stream sequence, event ID and payload digest. The segment chain digest includes each message's sequence, event ID, payload digest, byte count and producer identity where present. Segment integrity also covers the sealed flag and sorted producer-state digest.

The group registry itself holds the maintenance lease used by registration/removal/retention maintenance. Its lease fields are `lease_owner`, `lease_generation` and `lease_until`. Maintenance operations also fence each partition's `retention_generation` in its head. Consumer claims instead use the cursor's `owner_token`, `generation` and `lease_until`. Do not infer a sixth persisted claim table from the in-memory `ClaimState.claim_key`.

### Durable Streams limits and defaults observed in source

| Setting | Hard maximum / valid range | Default |
|---|---:|---:|
| Stream name | 1–96 bytes | None |
| Consumer-group name | 1–96 bytes | None |
| Route key | 1–128 bytes | None |
| Event ID | 1–128 bytes | None |
| Producer ID | 1–64 bytes | None |
| Partitions | 1–32 | Caller supplied |
| Payload bytes | 128–32,768 | 8,192 |
| Payload depth | 32 levels | Fixed |
| Payload nodes | 4,096 | Fixed |
| Segment messages | 1–64 | 24 |
| Segment bytes | At least payload limit + event ID + overhead, at most 262,144 | 131,072 |
| Batch messages | 1–min(32, max segment messages) | 16 |
| Retained segments | 2–128 | 32 |
| Consumer groups | At most 16 | Fixed |
| Producer IDs per partition | At most 128 | Fixed |
| Producer-state bytes per partition | At most 65,536 | Fixed |
| Consumer lease | 5–120 seconds | API default, validated per call |
| Maintenance lease | 600 seconds | Fixed |

The payload normalizer accepts only finite numbers, booleans, strings, dense arrays and string-keyed object tables. It rejects nil payloads, cyclic tables, metatables, mixed/non-string object keys, sparse arrays, unsupported value kinds, over-depth and over-node payloads. The stored payload bytes and digest are recomputed and checked on read; exact segment byte totals and sequence contiguity are validated.

### Physical key construction and adapter behavior

The stream hash is `SHA256(stream_name):sub(1, 28)`. The exact key encodings are:

| Key | Construction | Maximum observed length |
|---|---|---:|
| Manifest | `rs2m` + 28-hex stream hash | 32 |
| Head | `rs2h` + stream hash + base36(partition) | 34 |
| Group registry | `rs2g` + stream hash | 32 |
| Segment | `rs2s` + stream hash + 2-character zero-padded base36 partition + 11-character zero-padded base36 segment ID | 45 |
| Cursor | `rs2c` + first 36 hex chars of SHA-256(stream hash + NUL + group + NUL + partition) | 40 |

The stream adapter is injected by the caller; `DurableStreams.new` requires a store with `GetAsync`, `UpdateAsync` and `RemoveAsync`. It creates a `DataStoreGetOptions` object with `UseCache = false` for its reads. The source does not establish a universal DataStore name/scope for these keys; that comes from the application-supplied store.

The format-3 validator is deliberately strict. No automatic version-1/2 upgrade or downgrade was identified in the current stream parser. Do not add a format converter or change a key builder as part of the wake-up transport replacement. If old deployments used an earlier stream format, their exact data and conversion path must be separately identified before a vNext stream writer changes.

The stream implementation also contains a transient MessagingService wake-up adapter:

| Property | Current behavior |
|---|---|
| Physical topic | `rs2x` + SHA-256(namespace + NUL + "wakeup" + NUL + stream + NUL + partition) |
| Message envelope | Version 1; namespace, kind, message ID, sender and stream/partition/optional sequence |
| Default maximum message size | 1,024 bytes |
| Purpose | Wake a worker so it polls the durable stream; never the durable event record |

The spec explicitly calls for replacing current profile messaging, mailbox wakeups and stream wakeups with one cohesive private transport. Therefore the durable stream data keys remain provisionally in scope, but the `rs2x` transport topic and wake-up envelope should be retired and routed through the new fixed-shard notifier. Stream reads, consumer cursors and sequence positions remain authoritative.

## 6. CodeNumValue and numeric payload formats

CodeNum and CodeNumValue are optional application-facing number storage/formatting modules. RecordStore must not require CodeNum to load, open or save an ordinary profile.

Current CodeNumValue formats:

| Schema | Version | Handling |
|---|---:|---|
| `CodeNumValue` | 1 and 2 | Current JSON envelope schema |
| `AlyaNumValue` | 1 | Legacy compatibility decoder |
| `InfiniteMathValue` | 1 | Legacy compatibility decoder |
| `CodeNum` | 2 | Legacy compatibility decoder |

The wrapper can also accept raw strings beginning with `CN1|` or `CN2|`. The encoder emits `CN2|` for the current CodeNum format and wraps it as JSON `{schema, version, value}`. The wrapper limits serialized values to 199,999 bytes.

The `CodeNum` module currently reports version `0.6.0`; its internal numeric representation is separate from RecordStore's profile envelope. It is optional and should remain an independently installed app codec or example. Keep legacy decoders where existing player Value objects may contain those formats. Do not make RecordStore's core parser depend on this module.

## 7. Application purchase and entitlement stores

These are separate, domain-owned stores and not core profile formats. The current implementation is evidence that such keys may exist in projects using these optional modules, not evidence that every RecordStore deployment has them.

| Service | Default key prefix | Key suffix | Row schema |
|---|---|---|---|
| PurchaseDataStoreAuthority | `pa-` | Four-part 32-bit rolling hash of PurchaseId, 32 hex characters | Version 1 authority record; claimed/committed status, purchase/player/product identity, outcome, timestamps and fencing generation |
| PurchaseEntitlementDataStoreAuthority | `Ent_` | First 32 hex characters of SHA-256(player ID + ":" + entitlement ID) | Version 1 entitlement row; version 2 erased tombstone |

Both prefixes are configurable within the key-length constraints. The PurchaseDataStoreAuthority requires the caller to supply the DataStore name and defaults its scope to `global`. The entitlement authority also needs the configured store name when a native DataStore is used; alternatively, a caller-supplied adapter may be provided.

Purchase migration checkpoints are stored through a caller-provided checkpoint store and exact checkpoint key. The checkpoint schema is version 4. The source migration requires an immutable inventory manifest and expected digest; the key is not generated by RecordStore. Purchase receipt, inventory manifest, entitlement coordinator and processor modules are application business logic and should remain outside the two-module core. Their stores must be preserved if a consuming game still uses them.

## 8. Maintenance, quarantine and erasure stores

The maintenance and erasure modules use caller-supplied adapters, manifests and configuration. This pass did not find one universal store name or fixed key prefix that can safely be applied to every deployment.

Important observed concepts:

- Quarantine manifests use `rv2q-` keys and include an identity-bound audit/release state.
- Erasure manifests use `rv2erase-u` plus the UserId.
- Profile writes may carry a quarantine or erasure fence marker in reserved metadata/data fields.
- Purchase and entitlement services have their own tombstones and generation/revision fences.
- Maintenance adapters and bindings are configured around specific data families and manifest names.

These paths require per-application inventory and authorization checks before externalization. In particular, a new RecordStore core must not bypass an erasure fence, re-create a deleted record, or allow a stale session to write across a quarantine fence.

## 9. Baseline source and CI snapshot

This baseline is for the source commit identified at the top of this document. It is a source/CI baseline, not a Roblox live-service performance claim.

| Item | Snapshot |
|---|---:|
| `src/` Luau source files on main baseline | 30 |
| ModuleScripts in main baseline source layout | 29 |
| Server Scripts in main baseline source layout | 1 (`init.server.luau`) |
| Checked-in `tests/*.server.luau` regression scripts on main baseline | 22 |
| `bench/*.luau` benchmark/support scripts | 102 |
| Main `RecordStore.luau` size | 1,066,471 bytes |
| Main baseline `RecordStore.luau` newline-terminated line count | 26,437 |
| `RecordStoreV2.luau` size | 216,761 bytes |
| `RecordStoreV2.luau` newline-terminated line count | 4,236 |
| Line-anchored named-declaration/function-assignment rows across the original 30-file source baseline | 1,527 |

The original 30-file main source snapshot is listed in `docs/performance/recordstore-vnext-function-inventory.md`. The current PR source tree has 31 Luau files after adding `RSConfig.luau`. That first-pass function inventory has 1,527 line-anchored named-declaration/function-assignment rows on the original baseline and explicitly marks dispositions as preliminary. It uses line-anchored extraction rather than a Luau AST. It is not yet a full audit of every anonymous callback, closure, branch or side effect.


The current PR branch adds `RSConfig.luau` as a 31st `src/` Luau file (30 ModuleScripts plus the original initializer Script), and adds two regression scripts for 24 checked-in `tests/*.server.luau` files. The default install is deliberately narrower: exactly two ModuleScripts under `ServerScriptService.RecordStore`.

### Base-main snapshot checks (historical baseline)

The following GitHub Actions runs completed successfully against PR #86's source snapshot `bffed934ec250fef23e08a5b85cb88ce56262923`:

| Workflow | Run ID | Result | What it establishes |
|---|---:|---|---|
| Luau Regression Tests | `51872925875` | Success | Checked-in Lune/mock and Studio-targeted regression job steps passed |
| Luau Type Check | `51872925985` | Success | Existing Luau strict/type analysis and project builds passed |
| RecordStore Update Latency | `51872925878` | Success | Paired mocked Update benchmark completed |
| Bencher Continuous Benchmarks | `51872925907` | Success | Offline scheduler and stream benchmark diagnostics completed |

The CodSpeed paired Update benchmark uses 3,000 mocked updates per measured round. The baseline workload has one warmup and four measured rounds; the current workload has one warmup and fifteen measured rounds. CodSpeed marked both WallTime results as potentially unreliable because the benchmark ran outside a CodSpeed Macro Runner. The displayed 9.0 s baseline and 2.1 s current values are therefore not accepted as a performance claim and must not be used as the redesign's numeric target.

### Latest implementation-slice checks

On PR head `2bf704332bcb6461429c0febafb658cdcde8c4f1`:

| Workflow | Run ID | Result | What it establishes |
|---|---:|---|---|
| Luau Type Check | `51924890980` | Success | Full source analysis, two-module Rojo verifier, and strict/type fixtures passed. |
| Luau Regression Tests | `51924890990` | Success | All 32 regression workflow steps passed, including actual packaged RSConfig loading and complete v3 sidecar preservation. |

These checks validate the config-first constructor and test-harness wiring. They do not imply that the remaining persistence, scheduler or messaging redesign is complete. No Roblox Studio multi-server acceptance has been run.


The CI run establishes only the behavior exercised by its Lune, mock, static-analysis and CI benchmark workloads. No Studio multi-server acceptance, live DataStoreService verification, live MessagingService verification, real MemoryStore behavior, Roblox Script Profiler/MicroProfiler measurement or shutdown acceptance has been performed for this redesign.

### CI and documentation discrepancy

The root `AGENTS.md` refers to `src/AlyaNum/*`, but the current source tree contains `src/CodeNum/init.luau` and no `src/AlyaNum/` directory. The current typecheck workflow also contains the stale AlyaNum path exclusion. This appears to be stale project documentation/configuration, not evidence that CodeNum is untyped. Correct the AGENTS wording in a separate documentation-only change after confirming whether any historical path remains intentionally excluded. Do not alter the CI workflow as part of this inventory task.

## 10. Compatibility decisions required before implementation

| Decision | Safe provisional rule |
|---|---|
| Profile key/store/scope | Preserve the existing tuple by default. Any rename requires an explicit dual-read or migration plan. |
| Envelope implementation 1 | Keep legacy parsing and dedicated regression fixtures. |
| Envelope implementation 2 | Keep as the normal write format unless the future schema explicitly changes it. |
| Envelope implementation 3 | Continue reading and preserving sidecars; do not drop them merely because the APIs are removed. |
| Future envelope version | Fail closed. |
| Tombstones | Preserve deletion and generation semantics; never initialize defaults over a tombstone. |
| Session lease and fence metadata | Preserve exact ownership/fencing semantics and all metadata needed for unknown-write reconciliation. |
| Legacy queue / Mailbox V2 keys | Stop new writes only as part of an approved retirement; do not bulk-delete or reuse prefixes. |
| `rv2*` domain stores | Externalize or retire by feature and consumer inventory; preserve data unless an owner approves its lifecycle. |
| Durable Streams `rs2*` keys | Keep provisionally; complete manifest format and storage audit before changing stream writers. |
| Stream wake-up `rs2x` topics | Replace with the single fixed-shard advisory transport from the redesign spec. |
| CodeNumValue legacy envelopes | Keep optional decoding compatibility outside the core. |
| Purchase, entitlement, maintenance and erasure stores | Keep application-owned with their own config, fences and operational tests. |

## 11. Next audit work

The next source pass must close these specific gaps before the implementation starts:

1. Complete deployment-specific caller-owned store-name/scope/key inventories for the optional maintenance, quarantine, erasure and purchase families; source alone cannot establish how consuming games configured them.
2. Enumerate every `RecordStoreV2` durable family, including trace, migration, quarantine, saga, erasure, projection, rebuild and reservation records, with all format versions and caller-owned store names.
3. Enumerate each maintenance and purchase adapter's exact configured store name, scope, key and record schema from its caller rather than assuming defaults.
4. Verify the deployed application call sites for Mailbox V2, queue, inbox, transaction, outbox, durable streams, purchase, maintenance, quarantine and erasure APIs.
5. Add fixture-based compatibility tests for each profile envelope version and any historical queue/mailbox record format retained for export or inspection.
6. A token-aware lexical function/closure inventory is now available; obtain a Luau AST/parser tool in a connected build environment before claiming parser-backed scope/capture analysis. Classify anonymous callbacks, yielded operations, DataStore transforms and event handlers by call path.

No implementation should delete a format merely because its writer or public API is being removed.

## References

- [Roblox MessagingService reference](https://create.roblox.com/docs/reference/engine/classes/MessagingService)
- [Roblox cross-server messaging guide](https://create.roblox.com/docs/cloud-services/cross-server-messaging)
- [Roblox GlobalDataStore reference](https://create.roblox.com/docs/reference/engine/classes/GlobalDataStore)
- [Roblox DataStore caching and versioning](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching)
- [Roblox DataStore best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)
- [Roblox DataStore error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)


### RecordStoreV2 row shapes and operation namespaces

The following shapes were verified in the current `RecordStoreV2.luau` source. They are opt-in stores that use an application-supplied adapter; the repository does not establish one universal DataStore name or scope for them.

| Key family | Persisted version / identity | Important fields and bounds |
|---|---|---|
| `rv2t-` trace | `version = 1`; exact `operation_id` must match the unhashed key input | `events` array, `truncated`, `updated_at`; event identities deduplicated and sorted; maximum 128 retained events. Local ring events are process-local and are not the same as durable trace records. |
| `rv2m-` migration manifest | `version = 1`; store name, migration ID, revision, consecutive from/to schema versions | Stable `store_name`, `id`, `revision`, `from_version`, `to_version`; durable status and operation/checkpoint metadata are added as migration progresses. Existing manifest identity conflicts must fail rather than overwrite another migration. |
| `rv2q-` quarantine audit | `version = 1`; canonical exact profile identity text | Store name, scope, profile key, quarantine ID, phase/status, observed source revision/generation, operator, reason, timestamps, optional resolution ID and resolution operator/reason/time. Legal statuses are `quarantined`, `release_pending`, `resolved`. |
| `rv2s-` transfer saga | `version = 1`; exact transfer ID and canonical request material | Phase/status, created/updated time, attempts, bounded transition history (maximum 32), per-leg outcomes (reserve/credit/refund/settle, at most four), optional last error and manual-resolution details. The allowed phase/status combinations are validated. |
| `rv2erase-u` erasure manifest | `version = 1`; UserId and erasure ID | Status, cursor, completed count, dense bounded entries with exact DataStore name/scope/key/generation, coverage per family, template snapshot, coverage-verification and optional writer-inventory attestation, creation/update/completion times and last error. Cursor must equal completed count; manifest entries and family coverage are validated before execution. |
| `rv2p-` projection entity | `version` equals the caller-registered projection version; identity is projection name + entity ID | Projection name, entity ID, projected value, source revision, updated time and recent event receipts. The recent-event list is capped at 64 and distinguishes duplicate event ID with same fingerprint from conflicting reuse. |
| `rv2rb-` projection rebuild checkpoint | `version` equals the registered projection version; rebuild ID, projection name and source snapshot ID must match | Status (`in_progress`, `unknown`, `blocked`, `completed`), pages, processed count, cursor, timestamps and last error. Durable rebuild progress is checkpointed after page application; an uncertain checkpoint is reconciled by exact manifest comparison. |
| `rv2u-` unique reservation | No explicit row version field in the current source; namespace, unique value and entity ID bind the key | Namespace, unique value, entity ID, operation ID and creation time. Exact same identity is duplicate; a different entity or request is conflict. Do not add a guessed version number to legacy rows. |

The current V2 module also generates operation identity strings such as:

- `rv2:inbox:` + a digest of batch identity;
- `rv2:inbox-prune:` + a digest of the prune request;
- `rv2:migrate:` + a digest of store/migration/revision;
- `rv2:restore:` + a digest of restore ID;
- `rv2:transfer:` + a digest of transfer identity.

These strings are **operation IDs passed into the Record profile transaction path**, not separate DataStore key prefixes. Their receipts are stored inside the profile envelope's implementation-version-3 `sidecars.transaction_receipts` (and related inbox/outbox sidecars), not under an `rv2:...` top-level DataStore key family. This distinction matters when removing general transaction APIs: stop generating new business transaction receipts only after feature retirement is approved, but continue reading and preserving existing v3 sidecars. Core RecordStore persistence write IDs remain a separate mechanism and are not removed.

The Reserved application-data namespaces `__recordstore_` and `__recordstore_v2_` are also embedded profile-data keys, not standalone DataStore key prefixes. Their collision protection must remain intact until every V2 consumer has been externalized and the reserved-field compatibility plan is explicit.


## Current redesign-branch source layout

The persisted-format and source-size baseline tables above use the original 30-file main snapshot at `f9d7295095c4ea63d695524c8526fb798ba54f50`. The redesign branch adds one runtime ModuleScript, `src/PlayerDataInitializer/RSConfig.luau` (29 newline-terminated lines, `--!strict`, declarative table frozen at the root and nested table levels). The current branch therefore contains 31 source Luau files: the original 29 ModuleScripts plus initializer Script, and the new RSConfig ModuleScript. The default Rojo project maps exactly two ModuleScripts; source file count and installed ModuleScript count are different measures.
