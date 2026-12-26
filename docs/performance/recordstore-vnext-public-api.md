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

local activeRecords = {}
local openingPlayers = {}

local function openPlayer(player: Player)
    if activeRecords[player] ~= nil or openingPlayers[player] then
        return
    end

    openingPlayers[player] = true
    local record = RecordStore.new(RSConfig, tostring(player.UserId))
    local status, message = record:Open()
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

~~~luau
RecordStore.new(config: Config, profile_id: string, overrides: ProfileOverrides?): Record

-- Existing constructor remains supported during the compatibility window:
RecordStore.new(name: string, scope: string, key: string, options: Options): Record
~~~

- The new overload validates the config snapshot and profile identifier synchronously.
- It composes the physical profile key as `config.key_prefix .. profile_id` exactly once and validates the final key against the existing Roblox DataStore key limit.
- It resolves DataStore name/scope from config, copies `config.options`, applies the top-level `schema_version`, and applies only the supported per-profile overrides.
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
| `PublishMessageAsync` | `accepted`: MessagingService accepted the publish request | `unknown`: acceptance could not be determined; `invalid`, `capacity`, `disabled` |

The table is the target public distinction, not a promise that every current implementation path already returns these exact codes. Add fixture-based tests for each method before implementation is considered complete.

`unknown` from Save/Close/Delete is an uncertain durable outcome. It requires reconciliation and mutation fencing; callers must not blindly repeat the logical write with a new operation ID. `unknown` from PublishMessageAsync is only an uncertain MessagingService publish result. It is not durable profile state and must not be described as a DataStore write uncertainty.

For profile opening, missing data may be initialized only when the authoritative DataStore read has been confirmed to be genuinely missing and the new-profile write/lease has been confirmed. A corrupt/future/tombstoned/ambiguous record is never a successful default-data path.

## 5. New cross-server profile messaging API

Replace per-profile dynamic topics, direct handoff channels, and stream-partition topic subscriptions with one internal fixed-shard transport.

~~~luau
type MessagePublishStatus =
    "accepted"
    | "unknown"
    | "invalid"
    | "capacity"
    | "disabled"

type MessagePublishResult = {
    Status: MessagePublishStatus,
    MessageId: string,
}

type MessageSubscription = {
    Disconnect: (self: MessageSubscription) -> (),
}

record:PublishMessageAsync(
    message_type: string,
    payload: JsonValue?,
    ttl_seconds: number?,
    message_id: string?
): (MessagePublishResult, string?)

record:SubscribeMessages(
    observer: (message: ProfileMessage) -> ()
): (MessageSubscription?, ResultCode, string?)
~~~

Contract:

- Messages are sent only for the profile represented by this active Record. The receiver is selected by a stable profile-routing fingerprint derived from the configured store identity and physical profile key. The fingerprint is an address, not a secret; never include the raw store name, scope, profile key, UserId, session token or fencing token in the message body.
- Physical topic is chosen from a validated fixed namespace and shard count. Each server keeps at most one subscription per configured shard while it has at least one active record; there is no per-profile or per-stream subscription. Received messages are routed locally by fingerprint to the matching active record.
- Envelope is versioned, size-bounded, namespace-bound, target-bound, TTL-bounded and rate-limited.
- The API returns a separate `MessagePublishResult`, not a persistence `ResultCode`. `accepted` means MessagingService accepted the publish request; `unknown` means the publish call failed ambiguously and the message may or may not have been accepted. Neither status says that another server received or processed it.
- A MessageId is generated once before publish and is returned even when acceptance is unknown. The caller may retry with that same ID; receiving servers use bounded in-memory deduplication. Reusing an ID with different content is invalid. Deduplication is not a durable receipt.
- Duplicate, reordered, expired and lost messages are valid transport outcomes. A successful callback is not guaranteed.
- Loss, expiry, subscription disconnect, callback exception, rate limiting or service failure cannot block profile persistence. The application must not rely on messaging as a durable work queue.
- Internal takeover messages use reserved internal message kinds and remain separate from application message callbacks. They only prompt or coordinate an authoritative DataStore read/reconciliation; a message never grants or releases a lease or authorizes a profile write.
- Callback dispatch uses a bounded local queue, bounded concurrency and per-handler exception isolation. Slow or failing handlers cannot block DataStore work.
- Subscriptions are local handles. Disconnect removes only that local handler; the shared shard subscriptions remain until no active profile needs them. All shared connections/tasks are released at shutdown.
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
- The exact shape of per-profile overrides accepted by the config-first constructor.
- Final numeric limits and exact config defaults after source/Roblox budget review.
- Final numeric limits and exact config defaults after source/Roblox budget review.
- The external application's acceptance of the explicitly removed Mailbox/inbox/business-transaction/outbox APIs.
- Studio tests for the new cross-server transport.

Until these are accepted, this document remains a proposed contract. Do not change runtime source merely to make it match this proposal.


## 11. API example correctness review

The consumer example uses the additive config-first constructor while the existing four-argument constructor remains supported. It includes its active-record and opening guards, initial existing-player scan, PlayerAdded/PlayerRemoving connections, and checks the exact successful Open codes. It closes a record if the player leaves while Open yields. The example is still illustrative: deployment tests must cover close/open races, server shutdown during an in-flight Open, and failed/uncertain Close. The core remains responsible for its own bounded BindToClose release path.

The result table makes local mutation acceptance distinct from durable save confirmation, and distinguishes uncertain MessagingService acceptance from uncertain DataStore commits. Existing result-code names and method signatures are retained during migration wherever they are not part of the explicitly removed feature set. This distinction is a required test invariant.
