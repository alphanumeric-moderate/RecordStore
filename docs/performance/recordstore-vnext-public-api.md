# RecordStore vNext proposed public API

## Status

This is the concrete Task 2 API proposal. It intentionally defines a breaking vNext contract; it does not claim the existing public API has no external users. The connected GitHub repositories contain no evident consumer project, but an actual deployed Roblox place or unlinked repository may still call removed methods.

Before implementation, the project owner must accept the breaking migration or provide the consuming game repository for call-site migration. This document is the proposed contract for review and implementation planning, not an implemented API.

## 1. Installed package contract

A Rojo project maps one folder to ServerScriptService:

~~~text
ServerScriptService
└── RecordStore
    ├── RecordStore (ModuleScript)
    └── RSConfig (ModuleScript)
~~~

Exactly two RecordStore-owned ModuleScripts are installed. No initializer Script is included. A game-owned Script handles PlayerAdded/PlayerRemoving and application-specific ValueBase/leaderstats integration. Tests, benchmarks, and application adapters remain in the repository but are not runtime children of the installed package.

RecordStore acquires Roblox services internally. The consumer does not construct DataStore, MessagingService, HttpService or MemoryStore adapters for ordinary profiles.

## 2. Beginner configuration

RSConfig returns one plain table. It contains stable store identity, application schema/default data, and a small set of safe operational settings. It contains no runtime objects, tasks, mutable state, dynamically changing queues, or service calls.

~~~luau
-- RSConfig.luau
return {
    store_name = "PlayerData",
    scope = "global",
    key_prefix = "Player_",

    schema_version = 1,

    default_data = {
        kills = 0,
        equipped = "Default",
        admin = false,
    },

    autosave_interval = 90,
    lease_duration = 180,
    lease_renewal = 60,

    retry_attempts = 5,
    operation_deadline = 20,
    shutdown_deadline = 25,

    messaging = {
        enabled = true,
        namespace = "my-game",
        shard_count = 8,
        message_ttl_seconds = 10,
        max_message_bytes = 850,
        max_pending_messages = 128,
        max_publish_per_second = 8,
    },

    limits = {
        max_data_nodes = 8192,
        max_data_depth = 64,
        max_encoded_bytes = 200000,
    },
}
~~~

Values above are a documentation example, not an assertion that each numeric limit is already implemented. Before implementation, defaults and allowed ranges must be aligned with current source limits, Roblox service budgets, and the persisted-data contract.

Do not expose internal scheduler algorithm selection, DRR weights, shadow rollout knobs, queue internals, retry token balances, lease tokens, owner IDs, or private operation IDs in beginner configuration. Those are implementation policy, not application data.

The core validates types, finite numeric values, bounds, topic namespace, message settings, key length after prefix application, and cross-field lease timing. It then freezes or privately copies a normalized config snapshot. Invalid or unknown fields fail construction with a precise error; values are never silently clamped unless that field's contract explicitly says so.

## 3. Minimal consumer flow

~~~luau
-- Game-owned server Script, not part of the RecordStore package.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local package = ServerScriptService:WaitForChild("RecordStore")
local RecordStore = require(package:WaitForChild("RecordStore"))
local RSConfig = require(package:WaitForChild("RSConfig"))

local function openPlayer(player: Player)
    local record = RecordStore.new(RSConfig, tostring(player.UserId))
    local status, message = record:Open()

    if status ~= "created" and status ~= "loaded" then
        player:Kick("Your data could not be loaded safely.")
        return
    end

    record:Update(function(data)
        data.last_join = os.time()
        return data
    end)

    return record
end

local function closePlayer(player: Player)
    local record = activeRecords[player]
    if record ~= nil then
        record:Close()
        activeRecords[player] = nil
    end
end
~~~

The sample deliberately leaves the active-record map and Player lifecycle wiring as application code. A production example must additionally handle PlayerRemoving/BindToClose races, failed Open, and the application's own ValueBase binding. The RecordStore module itself binds bounded shutdown handling for its active records.

## 4. Core public API

### Construction and identity

~~~luau
RecordStore.new(config: Config, profile_id: string): Record
~~~

- Validates the config snapshot and profile identifier synchronously.
- Applies the configured key prefix exactly once.
- Resolves DataStore name/scope from config.
- Does not load data, yield, create a session, or write DataStore state.
- Invalid config/key input throws a typed construction error before the record is published to application code.
- The raw physical profile key and ownership token are not exposed by a mutable public field.

### Lifecycle

~~~luau
record:Open(default_data: ProfileData?): (OpenResult, string?)
record:Save(reason: string?): (SaveResult, string?)
record:Close(): (CloseResult, string?)
record:Delete(): (DeleteResult, string?)
~~~

- Open uses the explicit default_data argument when supplied, otherwise a detached copy of RSConfig.default_data. Defaults are used only for a genuinely missing profile after successful ownership acquisition.
- Open never replaces corrupt, unsupported, future-version, tombstoned, or ambiguous data with defaults.
- Close resolves or reports an uncertain durable operation before relinquishing ownership. It does not silently discard dirty data.
- Delete writes the existing tombstone/fencing model. It is not RemoveAsync and cannot be followed by implicit resurrection.
- All DataStore operations keep current unknown-write reconciliation and stale-generation protections.

### Data access and mutation

~~~luau
record:Get(): ProfileData?
record:Update(callback: (draft: ProfileData) -> ProfileData?): (MutationResult, string?)
record:Patch(operations: { PatchOperation }): (MutationResult, string?)
record:Reconcile(template: ProfileData): (MutationResult, string?)
record:Touch(): (MutationResult, string?)
record:GetLastSaved(): DurableSnapshot?
record:IsDirty(): boolean
~~~

- Get returns a detached copy.
- Update receives a detached draft and publishes only a validated detached result. The callback must not yield or perform external side effects. It must not call Save/Close or start another durable operation on the same record.
- The Update callback is not an UpdateAsync transformer. It runs outside DataStore transforms and does not receive a persistence retry.
- Patch and Reconcile remain only if Task 2 confirms their API value. If either is removed, its atomicity and no-partial-mutation guarantees must still be tested through the remaining mutation API.
- Touch remains only if a consumer needs explicit dirty marking without changing data.
- The public mutable Data field is removed. It bypasses copy isolation and forces the core to detect arbitrary external mutations. Consumers must use Get/Update. This is a breaking change.

### State and diagnostics

~~~luau
record:GetKey(): string
record:GetState(): SessionState
record:GetRevision(): number
record:GetGeneration(): number
record:IsOpen(): boolean
record:CanMutate(): (boolean, string?)
record:GetDurabilityStatus(): DurabilityStatus
record:GetLastError(): RecordError?
RecordStore.get_health_snapshot(): HealthSnapshot
RecordStore.shutdown(): ()
~~~

- GetState exposes lifecycle status, not authority.
- GetGeneration is an observation of the current session generation, not a token that a caller may present to authorize writes.
- GetDurabilityStatus explicitly identifies unknown outcomes, dirty age, last confirmed revision, and whether mutation is blocked.
- The health snapshot states that its evidence scope is the current server's loaded records; it must not imply global store health.

### User IDs and metadata

~~~luau
record:GetUserIds(): { number }
record:SetUserIds(user_ids: { number }): (MutationResult, string?)
record:AddUserId(user_id: number): (MutationResult, string?)
record:RemoveUserId(user_id: number): (MutationResult, string?)
record:GetMetadata(): Metadata
record:SetMetadata(metadata: Metadata): (MutationResult, string?)
record:UpdateMetadata(callback: (draft: Metadata) -> Metadata): (MutationResult, string?)
~~~

Keep these only if the Roblox DataStore UserIds/metadata fields remain part of the supported core contract. Metadata update callbacks are non-yielding, receive detached input, and cannot cause DataStore side effects directly.

### Change notifications

~~~luau
record:SubscribeChanges(observer: (event: ChangeEvent) -> ()): (ChangeSubscription?, ResultCode, string?)
~~~

Keep as a bounded local observer API only if its memory and callback guarantees remain valuable. Observer calls receive detached event payloads. A slow or failing observer cannot block persistence or escape its configured queue bound. On overflow, events may be coalesced only into a documented truncated full snapshot; no event loss may be represented as complete detail.

## 5. New cross-server profile messaging API

Replace per-profile dynamic topics, direct handoff channels, and stream-partition topic subscriptions with one internal fixed-shard transport.

~~~luau
record:PublishMessageAsync(
    message_type: string,
    payload: JsonValue?,
    ttl_seconds: number?
): (MessageResult, string?)

record:SubscribeMessages(
    observer: (message: ProfileMessage) -> ()
): (MessageSubscription?, ResultCode, string?)
~~~

Contract:

- Messages target the active profile owner identified by a one-way opaque profile fingerprint. Do not publish the raw store name, scope, profile key, user ID, session token or fencing token.
- Physical topic is chosen from a validated fixed namespace and shard count. There is no per-profile or per-stream topic creation.
- Envelope is versioned, size-bounded, namespace-bound, target-bound, TTL-bounded and rate-limited.
- Message IDs are generated once and retained across an uncertain publish retry.
- Duplicate and reordered messages are valid inputs. Deduplication is bounded and only suppresses redundant callbacks; it is not a durable receipt.
- Publish success means the MessagingService accepted the publish request, not that any server received or processed it.
- Loss, expiry, subscription disconnect, callback exception, rate limiting, or service failure cannot block profile persistence. The application must not rely on messaging as a durable work queue.
- Internal takeover messages trigger a fresh authoritative DataStore read/reconciliation. They never release a lease, transfer ownership, or mutate the profile solely because a message arrived.
- Callback dispatch uses a bounded local queue, bounded concurrency and per-handler exception isolation.
- Start/stop/close/reconnect are explicit and all connections/tasks are released at shutdown.
- Durable Streams, if retained, use this private transport for wake hints. Their durable sequence/consumer state remains in their own DataStore format.

This API is profile-targeted, not a general pub/sub or server-command framework. Remove the public TransientMessaging factory and the old topic-per-stream/partition client. If a general-purpose messaging facility is needed, it belongs in a separate application library.

## 6. Durable Streams decision

Durable Streams are not one of the explicit Mailbox V2, inbox, generic business transaction or outbox removals. Keep them provisionally as a distinct durable event-log capability, subject to a separate API and format review.

- Keep current stream manifests, partition heads, segments, groups, consumer cursors, event IDs, sequence ranges, retention and integrity fields readable.
- Preserve its public methods only if the Task 1/2 caller inventory confirms actual supported use.
- Remove the standalone transient wake-up API; stream workers can use the shared internal fixed-shard transport or bounded polling.
- Do not merge stream events with profile message notifications.
- Do not alter stream format versions or key prefixes in the first transport migration.

## 7. Explicitly removed API surface

Remove the public types, methods, configuration and exports for:

- Mailbox V2 factory, mailbox client and every Mailbox instance method.
- Legacy durable queue enqueue/process/inspect/dead-letter APIs.
- Transactional inbox and receipt methods.
- General-purpose idempotent business transaction API and transaction receipt status.
- Transactional outbox read/dispatch/prune APIs and outbox event adapters.
- Mailbox V3-to-V2 migration/import APIs.
- Mailbox-specific MemoryStore acceleration and wake-up queue adapters.
- Public scheduler selection, shadow rollout, replay and raw scheduling interfaces.
- Internal SHA-256 export, raw identity internals, handoff internals and public TransientMessaging client.

The following persistence safety mechanisms are expressly **not removed**:

- stable persistence write IDs;
- write/lease/release uncertain-outcome reconciliation;
- session leases and fencing generations;
- profile revision checks and dirty watermark accounting;
- tombstone, quarantine or erasure fences still required by supported operations;
- legacy profile envelope parsing and preservation of known old sidecar fields.

## 8. Migration map from the current API

| Current surface | vNext |
|---|---|
| RecordStore.new(store_name, scope, key, options) | RecordStore.new(RSConfig, profile_id) |
| Record:Open(default_data, recreate?) | Record:Open(default_data?) ; remove implicit recreate flag |
| Record.Data mutable field | Removed; use Get/Update |
| Record:Get() | Retained as detached copy |
| Record:Update(callback) | Retained with explicit no-yield/no-external-side-effect contract |
| Record:Save(reason?) / Close() / Delete() | Retained |
| Record:TransactAsync and receipt status | Removed |
| Record:ApplyInboxAsync | Removed |
| Record:CommitWithOutboxAsync / GetOutboxAsync / DispatchOutboxAsync / PruneOutboxAsync | Removed |
| Record:GetMailboxOwner / CreateMailboxStoreAdapter / BindMailboxV2Async | Removed |
| Record:EnqueueAsync / ProcessQueueAsync / GetQueueAsync / dead-letter methods | Removed |
| Record:MessageAsync | Replaced by PublishMessageAsync, with best-effort-only semantics |
| RecordStore.MailboxV2 / TransientMessaging | Removed; new profile message methods are on Record |
| RecordStore.DurableStreams and worker/publisher factories | Provisional retain; private shared transport for wake hints |
| RecordStore.Mock | Test-only surface; not a supported game API |
| PlayerData / PlayerDataCore / ValueBase wrappers | Application-owned bootstrap/integration, not part of RecordStore package |

The migration guide must show how to replace direct Data access, durable mailbox calls, transaction/inbox/outbox workflows, and old message callbacks. It must explicitly identify old DataStore key families that remain untouched after the old writers are removed.

## 9. Exact public return/error model to implement

Use the current typed ResultCode family as the starting point, but remove feature-only codes where no retained API uses them. A method must document its success codes and all expected failure codes.

Core outcome distinctions that must remain explicit:

- confirmed success;
- no-op/clean state;
- invalid request/configuration;
- validation or schema failure;
- conflict or stale ownership;
- capacity/backpressure;
- budget/deadline/retry exhaustion;
- corrupt, legacy, future schema or tombstone;
- **unknown durable outcome**, requiring reconciliation and mutation fencing.

Do not collapse unknown into retryable. Do not report "published" as "delivered" for MessagingService. Do not use a boolean that makes a durable result look successful when it is uncertain.

## 10. Decisions that remain gated

- Durable Streams external consumer inventory and final keep/remove decision.
- Whether Patch, Reconcile, metadata/UserIds and SubscribeChanges remain public.
- Final numeric limits and exact config defaults after source/Roblox budget review.
- The external application's acceptance of removed public APIs and removal of mutable Record.Data.
- Studio tests for the new cross-server transport.

Until these are accepted, this document remains a proposed contract. Do not change runtime source merely to make it match this proposal.
