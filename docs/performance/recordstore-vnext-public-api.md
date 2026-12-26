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

RecordStore acquires Roblox services internally. The consumer does not construct DataStore, MessagingService, HttpService or MemoryStore adapters for ordinary profiles.

## 2. Beginner configuration

RSConfig returns one plain table. It contains stable store identity, application schema/default data, and a small set of safe operational settings. It contains no runtime objects, tasks, mutable state, dynamically changing queues, or service calls.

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

The values and fields above match the checked-in RSConfig module and current Options normalizer. They preserve the current PlayerDataCore store identity so the new constructor continues reading the same physical profile keys.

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

    local updateStatus, updateMessage = record:Update(function(data)
        data.last_join = os.time()
        return data
    end)

    if updateStatus ~= "success" then
        warn("RecordStore Update failed:", player.UserId, updateStatus, updateMessage)
    end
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

- The new overload synchronously validates the config/override field sets, store identity, physical key, and normalized options. On first use of a config-table object, it deep-copies and recursively freezes `config.default_data` in a weak-key cache; later records built from that same object share this immutable template. The full profile-data shape and configured validator checks run during `Open()` before any acquisition write.
- It composes the physical profile key as `config.key_prefix .. profile_id` exactly once and validates the final key against the existing Roblox DataStore key limit.
- It resolves DataStore name/scope from config, copies and validates `config.options` (including its required `schema_version`), and applies only the supported per-profile overrides (`user_ids` and `metadata`).
- `Open()` deep-copies the shared immutable template into each profile, so profile data remains independently mutable and no profile can mutate another profile's defaults. Treat a config table's `default_data` as immutable after its first constructor call; to adopt a new default at runtime, construct a new config table. An explicit `Open(default_data, recreate)` argument still takes precedence.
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

- Use exactly 8 fixed topic shards per configured namespace. The namespace is the validated existing `message_topic_prefix`; topic names are `namespace .. "s" .. shard_index`. Profile identity never appears in a topic name.
- A stable SHA-256 fingerprint of `store_name .. NUL .. scope .. NUL .. physical_profile_key` selects one shard and routes the envelope to the local Record. The full fingerprint is carried in the envelope; raw store name, scope, physical key and UserId are not.
- Each server keeps one MessagingService subscription per shard while at least one local profile is registered on that shard. A per-shard local routing map delivers each message to the matching active/pending Record. Disconnecting one Record removes only its handler; the shared connection remains while any local handler needs it.
- The existing public `MessageAsync(message_type, data?)` signature remains unchanged. The envelope is an internal protocol-v2 structure, not a new public type.
- Every envelope is size-bounded, versioned, namespace-bound, target-fingerprint-bound, timestamped, TTL-limited, and rate-limited. The encoded whole envelope must fit the current `MAX_MESSAGE_BYTES` cap; malformed or expired messages are dropped before callbacks.
- Authenticate protocol-v2 envelopes with HMAC-SHA256 keyed by the profile's current durable session token. The token is used as a local signing/verification key and is **never included in the envelope**. Normal owner messages are signed with the sender's current token; a takeover request is signed with the target session token already read from the authoritative DataStore record; the target verifies with its own in-memory token. Handoff acknowledgements are verified by the requester with its stored target-token snapshot. Invalid signatures are dropped.
- Canonical HMAC input is an ordered, length-prefixed sequence of protocol version, kind, namespace, target fingerprint, sender/requester JobIds, request ID, message type, generation, target JobId, handoff status, the already-encoded data JSON string, created-at time and expiry time. Do not sign a re-encoded arbitrary Luau table with unspecified key iteration order.
- Generate one message/request ID before publish and reuse it across any retry. Maintain a bounded deduplication cache per shard for recent message IDs; deduplication is in-memory only and is not a durable receipt.
- Duplicate, reordered, expired and lost messages are valid outcomes. Publish success means only that MessagingService accepted the publish request; it does not mean another server received or processed the message.
- A takeover message is an authenticated advisory request. The target still checks its local generation/token and follows the existing fenced `complete_deferred_takeover` path; the message cannot release a lease or authorize a write by itself. The requester continues DataStore reconciliation and normal lock/lease fallback if no acknowledgement arrives.
- Loss, expiry, subscription disconnect, callback exception, rate limiting or service failure cannot block profile persistence. Messages are not a durable work queue.
- Callback dispatch uses bounded local queues and concurrency with per-handler exception isolation. Slow/failing application callbacks cannot block DataStore operations.
- Shared shard subscriptions and worker tasks have explicit start/stop/reconnect/close behavior and are all released when the last local handler leaves or the server shuts down.
- Durable Streams, if retained, use the same private transport for wake hints. Their durable sequence/consumer state remains in the existing stream DataStore format.



- The existing method signature remains compatible. Existing `messaging_enabled`, `takeover_enabled`, `on_message`, and `message_topic_prefix` options continue to be accepted during the compatibility window. Normalize the old topic prefix into a validated fixed transport namespace; it must no longer create one topic per profile.
- Physical topic names are selected from a fixed, bounded shard set. The server keeps at most one subscription per configured shard while it has active records. Received envelopes are routed locally to the active record selected by an opaque, stable profile-routing fingerprint.
- The fingerprint is an address, not an ownership secret. Do not include raw store name, scope, profile key, UserId, session token, or fencing token in the application-visible message body.
- Envelope is versioned, namespace-bound, target-bound, TTL-bounded, size-bounded and rate-limited. Validate every field and encoded size before dispatch.
- Message IDs are generated once before publish. Retries after an ambiguous MessagingService result reuse the same ID. Receiving servers apply bounded in-memory deduplication; deduplication is not a durable receipt.
- Duplicate, reordered, expired and lost messages are valid outcomes. A successful `MessageAsync` result means only that MessagingService accepted the publish request. It does not mean another server received or processed it.
- Existing result-code shape remains `(ResultCode, string?)`. `unknown` means publish acceptance could not be determined; callers must not treat it as a durable DataStore write or assume delivery.
- Loss, expiry, subscription disconnect, callback exception, rate limiting or service failure cannot block profile persistence. Messages are not a durable work queue.
- Internal takeover/handoff messages are reserved internal kinds and are never passed to the application `on_message` callback. A hint may trigger an authoritative DataStore read and normal fenced transition. A message by itself never grants/releases ownership or authorizes a profile write.
- Callback dispatch uses bounded local queues and concurrency with per-handler exception isolation. Slow or failing callbacks cannot block DataStore operations.
- Shard subscriptions and worker tasks have explicit start/stop/reconnect/close behavior and are all released during shutdown.
- Durable Streams, if retained, use this same private transport for wake hints. Their durable event/sequence/consumer data remains in their existing DataStore formats.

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
