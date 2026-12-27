# RecordStore vNext proposed public API

## Status

This is the compatibility-first Task 2 API proposal. It defines an additive config-first constructor and a deliberately narrow removal list for Mailbox V2, inbox, generic business transactions/receipts, outbox/delivery, Mailbox migration/import, and the old transient wake-up client. Existing profile methods and the separate legacy durable queue remain supported. The connected GitHub repositories contain no evident consumer project, but an actual deployed Roblox place or unlinked repository may still call the explicitly removed methods.

The additive constructor and private configured-default snapshot have been implemented. Mailbox/inbox/transaction/outbox removals and the fixed-shard transport have not. Before removing those public APIs, the project owner must accept that breaking migration or provide the consuming game repository for call-site migration.

## 1. Installed package contract

A Rojo project maps one folder to ServerScriptService:

~~~text
ServerScriptService
└── RecordStore
    ├── RecordStore (ModuleScript)
    └── RSConfig (ModuleScript)
~~~

Exactly two RecordStore-owned ModuleScripts are installed. No initializer Script is included. A game-owned Script handles PlayerAdded/PlayerRemoving and application-specific ValueBase/leaderstats integration. Tests, benchmarks, and application adapters remain in the repository but are not runtime children of the installed package.

RecordStore acquires Roblox services internally. The consumer does not construct DataStore, MessagingService, HttpService or MemoryStore adapters for ordinary profiles. The persistence path does not require MemoryStore; the only planned MemoryStore use is the private shared publish-budget reservation for optional best-effort MessageAsync hints.

## 2. Beginner configuration

RSConfig returns one plain declarative table. The checked-in module freezes its top-level table, `default_data`, and `options` tables. It contains stable store identity, application schema/default data, and a small set of safe operational settings, but no runtime objects, tasks, queues, or service calls. Treat custom config tables as caller-owned immutable inputs while using them to create records.

~~~luau
-- RSConfig.luau
return {
    store_name = "PlayerData_Test1",
    scope = "global",
    key_prefix = "Player_",

    default_data = {
        kills = 0,
        equipped = "Default",
        admin = false,
    },

    options = {
        schema_version = 1,
        autosave_interval = 90,
        max_dirty_age_seconds = 180,
        lease_recovery_enabled = false,
        messaging_enabled = true,
        takeover_enabled = true,
        lease_duration = 180,
        lease_renewal = 60,
        retry_attempts = 5,
        operation_deadline = 20,
        shutdown_deadline = 25,
        shutdown_attempts = 2,
        budget_wait = 2,
    },
}
~~~

The values and fields above match the checked-in RSConfig module and current Options normalizer. The shipped module freezes its root table, `default_data`, and `options` tables. It preserves the current PlayerDataCore store identity so the config-first constructor continues reading the same physical profile keys.

Do not expose internal scheduler algorithm selection, DRR weights, shadow rollout knobs, queue internals, retry token balances, lease tokens, owner IDs, or private operation IDs in beginner configuration. Those are implementation policy, not application data.

The core validates types, finite numeric values, bounds, topic namespace, message settings, key length after prefix application, and cross-field lease timing. Every constructor call normalizes a detached options table for a newly created Record. If a Record already exists for the same store/scope/key identity, the constructor returns that existing handle with its original normalized options; later constructor arguments do not mutate a live Record's settings. The first constructor call using a config-table identity also deep-copies and recursively freezes one default-data template in a weak-key cache; Records created from that same config identity share the immutable template, and each Open receives its own deep copy as mutable profile data. Mutating `default_data` after the first constructor call is therefore ignored for subsequent Records built from that same table, while changing `options` before a later constructor call changes that later Record's normalized settings. Prefer freezing custom config tables as the shipped RSConfig does. Invalid or unknown fields fail construction with a precise error; values are never silently clamped unless that field's contract explicitly says so.

## 3. Minimal consumer flow

~~~luau
-- Game-owned server Script, not part of the RecordStore package.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local package = ServerScriptService:WaitForChild("RecordStore")
local RecordStore = require(package:WaitForChild("RecordStore"))
local RSConfig = require(package:WaitForChild("RSConfig"))

local activeRecords = {}
local openingPlayers = {}

local function openPlayer(player: Player)
    if activeRecords[player] ~= nil or openingPlayers[player] then
        return
    end

    openingPlayers[player] = true
    local record = RecordStore.new(RSConfig, tostring(player.UserId), {
        user_ids = { player.UserId },
    })
    local status, message = record:Open(RSConfig.default_data, false)
    openingPlayers[player] = nil

    if status ~= "created" and status ~= "loaded" and status ~= "already_open" then
        if player.Parent == Players then
            player:Kick("Your data could not be loaded safely.")
        end
        warn("RecordStore Open failed:", player.UserId, status, message)
        return
    end

    if player.Parent ~= Players then
        local closeStatus, closeMessage = record:Close()
        if closeStatus ~= "closed" then
            warn("RecordStore close after PlayerRemoving failed:", player.UserId, closeStatus, closeMessage)
        end
        return
    end

    activeRecords[player] = record

end

local function closePlayer(player: Player)
    local record = activeRecords[player]
    activeRecords[player] = nil

    if record ~= nil then
        local status, message = record:Close()
        if status ~= "closed" then
            warn("RecordStore Close did not confirm release:", player.UserId, status, message)
        end
    end
end

Players.PlayerAdded:Connect(function(player)
    task.spawn(openPlayer, player)
end)

Players.PlayerRemoving:Connect(closePlayer)

for _, player in Players:GetPlayers() do
    task.spawn(openPlayer, player)
end
~~~

The sample deliberately leaves the active-record map and Player lifecycle wiring as application code. A production example must additionally handle PlayerRemoving/BindToClose races, failed Open, and the application's own ValueBase binding. The RecordStore module itself binds bounded shutdown handling for its active records.

## 4. Core public API

### Construction and identity

The config-first overload is additive, not a replacement for the current constructor. Its config shape is deliberately small and matches the checked-in `RSConfig.luau` module:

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

RecordStore.new(config: Config, profile_id: string, overrides: ProfileOverrides?): Record

-- Existing constructor remains supported:
RecordStore.new(name: string, scope: string, key: string, options: Options): Record
~~~

- The new overload synchronously validates the config/override field sets, store identity, physical key, and normalized options. On first use of a config-table object, it deep-copies and recursively freezes `config.default_data` in a weak-key cache; later records built from that same object share this one immutable template. It does not retain a separate full default-data copy per Record. The full profile-data shape and configured validator checks run during `Open()` before any acquisition write.
- It validates the combined byte length before concatenation (`#key_prefix <= 50` and `#profile_id <= 50 - #key_prefix`), then composes the physical profile key as `config.key_prefix .. profile_id` exactly once.
- It resolves DataStore name/scope from config, copies and validates `config.options` (including its required `schema_version`) for each Record, and applies only the supported per-profile overrides (`user_ids` and `metadata`).
- `Open()` deep-copies the shared immutable template into each profile, so profile data remains independently mutable and no profile can mutate another profile's defaults. The config table's default-data template is captured on its first constructor call and remains fixed for that table identity; an explicit `Open(default_data, recreate)` argument still takes precedence. The core normalizes a fresh options copy for each new Record, so callers must not mutate a custom config table while constructing records; use a new, preferably recursively frozen config table when intentionally changing settings.
- It does not load data, yield, create a session, or write DataStore state.
- Invalid config/key input throws before a Record is returned.
- The existing four-argument overload remains available and preserves its current behavior. It is not silently reinterpreted as the new config overload.
- The raw physical profile key remains available through the existing `GetKey()`/identity API; session tokens and ownership authority remain private.

### Lifecycle

~~~luau
record:Open(default_data: ProfileData?, recreate: boolean?): (ResultCode, string?)
record:Save(reason: string?): (ResultCode, string?)
record:Close(): (ResultCode, string?)
record:Delete(): (ResultCode, string?)
~~~

- Open uses the explicit `default_data` argument when supplied; the config-first overload may pass a detached copy of `RSConfig.default_data` from the application bootstrap.
- Keep the existing explicit `recreate` boolean. It defaults to false. Only `recreate = true` authorizes the existing deliberate tombstone recreation path; this flag never bypasses corrupt/future-version/ambiguous-data checks.
- Defaults are used only when the authoritative record is genuinely missing or deliberate recreation is explicitly requested and validated. A missing or malformed read response is not treated as a missing profile.
- Open never replaces corrupt, unsupported, future-version or ambiguous data with defaults.
- Close resolves or reports an uncertain durable operation before relinquishing ownership. It does not silently discard dirty data.
- A `busy` Close has not started the release write; the caller may retry on the same handle after the in-flight queue work drains. An `unknown` Close is different: it may have committed, so the core retains the original release operation ID and automatically reconciles the uncertain result. Do not start a new logical close/write or treat the profile as released until the state reports `closed`.
- Delete writes the existing tombstone/fencing model. It is not RemoveAsync and cannot be followed by implicit resurrection.
- All DataStore operations keep current unknown-write reconciliation and stale-generation protections.
- Existing result codes `created`, `loaded`, `already_open`, `tombstoned`, `locked`, `unknown` and other current `ResultCode` values remain until the result-contract migration has tests and an explicit replacement table.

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

- Preserve the existing `Data` field and its documented mutable-while-active behavior for compatibility. The core detects direct mutations before save/inspection and detaches the data when ownership closes. This behavior is already part of the API and was not among the features requested for removal.
- Get continues to return a detached copy.
- Update receives a detached draft and publishes only a validated detached result. The callback must not yield, perform external side effects, or re-enter a durable operation on the same record.
- A callback throw, yield, nil result, invalid shape or validator rejection leaves the previous in-memory profile unchanged.
- `"success"` means the validated mutation was accepted locally and autosave was requested; it is not proof of durability. Use Save or the durability snapshot to observe confirmed persistence.
- The Update callback is not an UpdateAsync transformer. It runs outside DataStore transforms and does not receive a persistence retry.
- Keep Patch and Reconcile because they are existing, regression-tested mutation APIs and were not explicitly requested for removal. Any future removal requires a separate compatibility decision.
- Keep Touch as an explicit dirty-marking operation.
- Defensive-copy guarantees remain for Get, GetLastSaved, callback inputs and validator inputs, without breaking direct Data compatibility.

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

Keep UserIds and metadata operations as part of the core persistence contract. Metadata update callbacks are non-yielding, receive detached input, and cannot cause DataStore side effects directly.

### Change notifications

~~~luau
record:SubscribeChanges(observer: (event: ChangeEvent) -> ()): (ChangeSubscription?, ResultCode, string?)
~~~

Keep as a bounded local observer API. Observer calls receive detached event payloads. A slow or failing observer cannot block persistence or escape its configured queue bound. On overflow, events may be coalesced only into a documented truncated full snapshot; no event loss may be represented as complete detail.

### Result and failure semantics

Every mutating method returns a code plus an optional diagnostic message. The core starts with the existing `ResultCode` vocabulary, but removes codes that exist only for retired APIs.

| Method | Confirmed success code(s) | Important non-success outcomes |
|---|---|---|
| `Open` | `created`, `loaded`; `already_open` is an idempotent no-op for an already active handle | `locked`, `busy`, `fenced`, `corrupt`, `future_schema`, `tombstoned`, `legacy`, `budget`, `retry_exhausted`, `unknown` |
| `Update` | `success`: local validated state changed and autosave was requested | `invalid`, `validation`, `fenced`, `closing`, `capacity`, `busy` |
| `Save` | `saved`: durable snapshot and revision were confirmed | `busy`, `fenced`, `conflict`, `validation`, `future_schema`, `corrupt`, `budget`, `retry_exhausted`, `unknown` |
| `Close` | `closed`: final snapshot/release outcome was confirmed | `busy`, `fenced`, `conflict`, `validation`, `unknown` |
| `Delete` | `deleted`: tombstone and fencing outcome were confirmed | `fenced`, `conflict`, `validation`, `unknown` |
| `MessageAsync` | existing success result: MessagingService accepted the publish request | `unknown`: acceptance could not be determined; `invalid`, `capacity`, `disabled` |

The table is the target public distinction, not a promise that every current implementation path already returns these exact codes. Add fixture-based tests for each method before implementation is considered complete.

`unknown` from Save/Close/Delete is an uncertain durable outcome. It requires reconciliation and mutation fencing; callers must not blindly repeat the logical write with a new operation ID. `unknown` from MessageAsync is only an uncertain MessagingService publish result. It is not durable profile state and must not be described as a DataStore write uncertainty.

For profile opening, missing data may be initialized only when the authoritative DataStore read has been confirmed to be genuinely missing and the new-profile write/lease has been confirmed. A corrupt/future/tombstoned/ambiguous record is never a successful default-data path.

## 5. Cross-server profile messaging contract

Keep the existing public `Record:MessageAsync(message_type, data?)` method and its configured `on_message` callback during the redesign. Replace the implementation behind that API with one private, bounded, fixed-shard MessagingService transport. Do not require applications to adopt a new public publish/subscribe framework just to receive the reliability improvement.

~~~luau
record:MessageAsync(
    message_type: string,
    data: JsonValue?
): (ResultCode, string?)
~~~

Transport requirements:

- Use exactly 8 fixed topic shards for the single process-wide namespace active in one RecordStore server. The namespace is the validated existing `message_topic_prefix`; topic names are `namespace .. "s" .. shard_index`. Profile identity never appears in a topic name. The eight-subscription ceiling is process-wide, not multiplied by each config or namespace. The first active messaging-enabled Record claims the namespace; another Record configured with a different `message_topic_prefix` is rejected for messaging before a second shard set is created. Co-located DataStores must share one message namespace.
- A stable SHA-256 fingerprint of `store_name .. NUL .. scope .. NUL .. physical_profile_key` selects one shard and routes the envelope to the local Record. The full fingerprint is carried in the envelope; raw store name, scope, physical key and UserId are not.
- Each server keeps at most eight MessagingService subscriptions total, one per shard of the process-wide namespace, while any local profile is registered. A per-shard local routing map delivers a message to the matching active/pending Record. Disconnecting one Record removes only its handler; the shared connection remains while any local handler needs it.
- The existing public `MessageAsync(message_type, data?)` signature remains unchanged. The envelope is an internal protocol-v2 structure, not a new public type.
- Every envelope is size-bounded, versioned, namespace-bound, target-fingerprint-bound, timestamped, TTL-limited and rate-limited. Validate exact allowed fields, primitive types, nested payload shape, identifier lengths, finite timestamps, expiry, target identity, message kind and total encoded byte size before dispatch.
- Use a shared experience-wide MemoryStoreHashMap governor for RecordStore publishes, not an isolated per-server limit. The initial conservative ceiling is 20 reservations per 60-second window across every configured namespace and all eight shards combined. Reserve with a pure, bounded MemoryStoreHashMap:UpdateAsync transform; do not publish unless reservation is confirmed. The shared counter is advisory and non-durable. It leaves substantial quota headroom but cannot coordinate with external Open Cloud publishers or other systems, so platform throttling remains possible. Each successful `UpdateAsync` costs at least two MemoryStore request units; 20 reservations/minute therefore cost at least 40 request units/minute before contention. The documented game-level MemoryStore request quota is `1000 + 120 * concurrent users` units/minute and is shared with all other MemoryStore usage, including Open Cloud. Lower the ceiling or disable hints if that cost conflicts with the experience's other MemoryStore consumers.
- MemoryStoreService is used only by this best-effort messaging governor. It is not required for record creation, load, mutation, save, lease renewal, close or scheduler-critical persistence. If the shared reservation is denied, uncertain or unavailable, return/defer a capacity result and drop the hint. Do not bypass the governor with an uncoordinated local send, and do not block DataStore persistence.
- Keep MessagingService subscriptions bounded at eight total per server, with explicit reconnect backoff and handler lifecycle. The global publish governor and per-server subscription/callback bounds are distinct from DataStore request budgets.
- MessagingService provides best-effort transport, not application-level sender authentication. Treat every received field, including sender JobId/place identity, sequence, message ID, target fingerprint, message kind and payload, as untrusted input. Do not claim that an envelope is authenticated, authorized, or secret merely because it contains a signature derived from a profile session token. A server with access to the same DataStore can read the token; it is not a secret between servers in the same experience.
- A profile-routing fingerprint is an address, not an ownership secret. Never publish raw store name, scope, profile key, UserId, session token, fencing token, personal data or full profile payloads. Message payloads are visible to every server subscribed to the namespace's shards; callers must not send secrets or personal data.
- Generate one message/request ID before publish and reuse it across any retry. Maintain a bounded in-memory deduplication cache per shard for recent message IDs; deduplication is not a durable receipt.
- Duplicate, reordered, expired and lost messages are valid outcomes. A successful `MessageAsync` result means only that MessagingService accepted the publish request. It does not mean another server received or processed it. Its existing return shape remains `(ResultCode, string?)`; `unknown` means publish acceptance could not be determined, not that a DataStore write is uncertain.
- Any received notification, including a purported takeover/handoff request, can only wake a local handler and prompt a fresh authoritative DataStore read/reconciliation. The sender identity and requested action are not trusted. The normal session-token, fencing-generation, expected-revision and state-transition checks must independently authorize any change. A message by itself can never grant/release ownership, commit data, or bypass the existing lease protocol.
- Internal takeover/handoff hints are never passed to the application `on_message` callback. Application messages are dispatched only after namespace, routing, envelope and payload validation.
- Loss, expiry, subscription disconnect, callback exception, rate limiting or service failure cannot block profile persistence. Messages are not a durable work queue.
- Callback dispatch uses bounded local queues and concurrency with per-handler exception isolation. Slow/failing application callbacks cannot block DataStore operations.
- Shared shard subscriptions and worker tasks have explicit start/stop/reconnect/close behavior and are all released when the last local handler leaves or the server shuts down.
- Durable Streams, if retained, use the same private transport for wake hints. Their durable sequence/consumer state remains in the existing stream DataStore format.

Remove the public `RecordStore.TransientMessaging` factory and the old one-topic-per-stream/partition wake-up client. That adapter is replaced internally; consumers continue using the supported Durable Streams publisher/worker APIs. This transport is profile notification infrastructure, not a general pub/sub or server-command framework.

## 6. Durable Streams decision

Durable Streams are not one of the explicit Mailbox V2, inbox, generic business transaction or outbox removals. Keep them provisionally as a distinct durable event-log capability, subject to a separate API and format review.

- Keep current stream manifests, partition heads, segments, groups, consumer cursors, event IDs, sequence ranges, retention and integrity fields readable.
- Keep its public stream/partition event APIs and persisted formats during this migration; only replace the private transient wake-up adapter. A later removal requires a separate caller-compatibility decision.
- Remove the standalone transient wake-up API; stream workers can use the shared internal fixed-shard transport or bounded polling.
- Do not merge stream events with profile message notifications.
- Do not alter stream format versions or key prefixes in the first transport migration.

## 7. Explicitly removed API surface

Remove the public types, methods, configuration and exports for the features explicitly retired by this redesign:

- Mailbox V2 factory, Mailbox V2 client and its instance methods.
- Transactional inbox and inbox receipt methods.
- General-purpose idempotent business transaction API and its transaction-receipt status API.
- Transactional outbox read/dispatch/prune APIs and outbox delivery adapters.
- Mailbox V3-to-V2 migration/import APIs and adapters.
- Mailbox-specific MemoryStore acceleration and wake-up queue adapters.
- Public `RecordStore.TransientMessaging` client and old per-stream/per-partition wake-up subscription API.

Do not silently widen this list. The following are separate existing public capabilities and remain supported in this migration unless a later, separately reviewed decision changes them:

- Legacy durable per-profile queue APIs (`EnqueueAsync`, `ProcessQueueAsync`, queue inspection and dead-letter methods) and the static `RecordStore.enqueue_async` entry point. They use a separate queue key family and are not the Mailbox V2 API.
- `Record.Data`, current four-argument `RecordStore.new`, `Open(default_data, recreate?)`, `MessageAsync`, UserIds/metadata, Patch, Reconcile, observers, history/diagnostics and Mock test fixtures.
- Existing public scheduler administration functions remain as compatibility entry points while the new internal scheduler policy is rolled out. Newcomers do not configure fairness weights, queue internals or request reservations through `RSConfig`.
- Existing `RecordStore.SHA256` export remains during the compatibility window; internal code must not depend on consumers using it.
- Durable Streams is retained provisionally; only its old wake-up adapter is replaced.

The following persistence safety mechanisms are expressly **not** removed:

- stable persistence write IDs;
- write/lease/release uncertain-outcome reconciliation;
- session leases and fencing generations;
- profile revision checks and dirty watermark accounting;
- tombstone, quarantine or erasure fences still required by supported operations;
- existing legacy profile envelope parsing and preservation of known v3 sidecar fields, including old inbox/transaction/outbox sidecars.

Removing a public inbox/transaction/outbox writer does not authorize dropping the old sidecar payload from a loaded profile. The vNext decoder and serializer must preserve it unchanged enough that normal profile saves and lease renewals cannot destroy data written by an older server.

## 8. Migration map from the current API

| Current surface | vNext |
|---|---|
| `RecordStore.new(store_name, scope, key, options)` | Retained; additive `RecordStore.new(RSConfig, profile_id, overrides?)` |
| `Record:Open(default_data, recreate?)` | Retained, including the explicit tombstone recreation flag |
| `Record.Data` mutable field | Retained with the existing active-record mutation tracking and close-time detachment |
| `Record:Get()` | Retained as a detached copy |
| `Record:Update(callback)` | Retained with documented non-yielding/replay-free application callback semantics |
| `Record:Patch` / `Record:Reconcile` | Retained |
| UserIds / metadata / `SubscribeChanges` | Retained |
| `Record:Save()` / `Close()` / `Delete()` | Retained |
| `Record:TransactAsync` and transaction receipt status | Removed |
| `Record:ApplyInboxAsync` | Removed |
| `Record:CommitWithOutboxAsync` / `GetOutboxAsync` / `DispatchOutboxAsync` / `PruneOutboxAsync` | Removed |
| `Record:GetMailboxOwner` / `CreateMailboxStoreAdapter` / `BindMailboxV2Async` | Removed with Mailbox V2 |
| Mailbox migration/import APIs and adapters | Removed; old Mailbox keys remain untouched |
| `Record:EnqueueAsync` / `ProcessQueueAsync` / `GetQueueAsync` / dead-letter methods | Retained as the distinct legacy durable queue API |
| `Record:MessageAsync` | Retained; implementation moves to the fixed-shard best-effort transport |
| `RecordStore.MailboxV2` / `RecordStore.TransientMessaging` | Removed; Mailbox is retired and transient wakeups become private transport |
| `RecordStore.DurableStreams` and publisher/worker factories | Retained provisionally; wakeups use the shared private transport |
| `RecordStore.Mock` | Retained for deterministic testing and fault injection |
| PlayerData / PlayerDataCore / ValueBase wrappers | Application-owned bootstrap/integration, not required by the two-module package |

The migration guide must show how to replace transaction/inbox/outbox/Mailbox calls. It must also explain that their old persisted sidecar and Mailbox/queue key families are preserved for compatibility/retention and are not bulk-deleted by opening a profile. Existing code using `Data`, the four-argument constructor, `Open(..., recreate)`, or `MessageAsync` does not need an API-signature migration for this release.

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
- The exact shape of per-profile overrides accepted by the config-first constructor.
- Final numeric limits and exact config defaults after source/Roblox budget review.
- The external application's acceptance of the explicitly removed Mailbox/inbox/business-transaction/outbox APIs.
- The exact per-shard subscription lifecycle and whether the existing `on_message` callback requires additional message-filter fields; the current `MessageAsync` signature itself remains stable.
- Studio tests for the new cross-server transport.

Until these decisions and the remaining implementation/tests are accepted, this document remains the target contract. The config-first constructor is already implemented; the other proposed changes must still be independently reviewed and tested.


## 11. API example correctness review

The consumer example demonstrates the additive config-first constructor while the existing four-argument constructor remains supported. It includes its active-record and opening guards, initial existing-player scan, PlayerAdded/PlayerRemoving connections, and checks the exact successful Open codes. It closes a record if the player leaves while Open yields. The example is still illustrative: deployment tests must cover close/open races, server shutdown during an in-flight Open, and failed/uncertain Close. The core remains responsible for its own bounded BindToClose release path.

The result table makes local mutation acceptance distinct from durable save confirmation, and distinguishes uncertain MessagingService acceptance from uncertain DataStore commits. Existing result-code names and method signatures are retained during migration wherever they are not part of the explicitly removed feature set. This distinction is a required test invariant.
